-- Run once in a fresh Supabase project using SQL Editor.
begin;
create table public.hh_rooms (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);
create table public.hh_members (
  room_id uuid not null references public.hh_rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  seat text not null check (seat in ('B','Alex')),
  primary key(room_id,user_id),
  unique(room_id,seat),
  unique(user_id)
);
create table public.hh_events (
  id bigint generated always as identity primary key,
  room_id uuid not null references public.hh_rooms(id) on delete cascade,
  actor uuid not null references auth.users(id),
  property_id text not null check (length(property_id) between 1 and 100),
  kind text not null check (kind in ('add','edit','vote','status','comment')),
  payload jsonb not null check (jsonb_typeof(payload)='object' and octet_length(payload::text)<=16000),
  created_at timestamptz not null default now(),
  check (
    (kind in ('add','edit') and jsonb_typeof(payload->'address')='string' and jsonb_typeof(payload->'rent')='number')
    or (kind='vote' and payload->>'vote' in ('Like','Maybe','Pass'))
    or (kind='status' and payload->>'status' in ('New','Contacted','Tour','Applied','Rejected'))
    or (kind='comment' and jsonb_typeof(payload->'text')='string' and length(payload->>'text') between 1 and 2000)
  )
);
create index hh_events_room_order on public.hh_events(room_id,id);
alter table public.hh_rooms enable row level security;
alter table public.hh_members enable row level security;
alter table public.hh_events enable row level security;
revoke all on public.hh_rooms,public.hh_members,public.hh_events from anon,authenticated;
revoke all on sequence public.hh_events_id_seq from anon,authenticated;
grant select on public.hh_members,public.hh_events to authenticated;
grant insert(room_id,actor,property_id,kind,payload) on public.hh_events to authenticated;
grant usage on sequence public.hh_events_id_seq to authenticated;
create function public.hh_is_member(p_room uuid) returns boolean
language sql stable security definer set search_path='' as $$
  select exists(select 1 from public.hh_members where room_id=p_room and user_id=auth.uid())
$$;
revoke all on function public.hh_is_member(uuid) from public,anon;
grant execute on function public.hh_is_member(uuid) to authenticated;
create policy members_read on public.hh_members for select to authenticated
using(public.hh_is_member(room_id));
create policy events_read on public.hh_events for select to authenticated
using(public.hh_is_member(room_id));
create policy events_append on public.hh_events for insert to authenticated
with check(public.hh_is_member(room_id) and actor=auth.uid());
create function public.hh_create_room(p_seat text) returns uuid
language plpgsql security definer set search_path='' as $$
declare r uuid;
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  if p_seat not in ('B','Alex') then raise exception 'Invalid name'; end if;
  select room_id into r from public.hh_members where user_id=auth.uid();
  if found then raise exception 'You already belong to a hunt'; end if;
  insert into public.hh_rooms default values returning id into r;
  insert into public.hh_members(room_id,user_id,seat) values(r,auth.uid(),p_seat);
  return r;
end $$;
create function public.hh_join_room(p_room uuid,p_seat text) returns uuid
language plpgsql security definer set search_path='' as $$
begin
  if auth.uid() is null then raise exception 'Sign in first'; end if;
  if p_seat not in ('B','Alex') then raise exception 'Invalid name'; end if;
  perform 1 from public.hh_rooms where id=p_room for update;
  if not found then raise exception 'Invalid invite'; end if;
  if exists(select 1 from public.hh_members where room_id=p_room and user_id=auth.uid()) then return p_room; end if;
  if exists(select 1 from public.hh_members where room_id=p_room and seat=p_seat) then raise exception 'That name is already taken'; end if;
  insert into public.hh_members(room_id,user_id,seat) values(p_room,auth.uid(),p_seat);
  return p_room;
end $$;
revoke all on function public.hh_create_room(text),public.hh_join_room(uuid,text) from public,anon;
grant execute on function public.hh_create_room(text),public.hh_join_room(uuid,text) to authenticated;
commit;
