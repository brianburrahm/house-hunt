// Deploy as the Supabase Edge Function "listing-import".
// Fetches only public rental pages from explicit approved hosts; no user credentials forwarded.
import { createClient } from "npm:@supabase/supabase-js@2";
const origin="https://brianburrahm.github.io";
const cors={"Access-Control-Allow-Origin":origin,"Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type, x-supabase-client-platform, x-supabase-client-platform-version, x-supabase-client-runtime, x-supabase-client-runtime-version","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin"};
const respond=(data:unknown,status=200)=>new Response(JSON.stringify(data),{status,headers:{...cors,"Content-Type":"application/json","Cache-Control":"no-store"}});
const hosts=new Set(["zillow.com","www.zillow.com","realtor.com","www.realtor.com","trulia.com","www.trulia.com","hotpads.com","www.hotpads.com","apartments.com","www.apartments.com","homes.com","www.homes.com","redfin.com","www.redfin.com","har.com","www.har.com","rent.com","www.rent.com","rentals.com","www.rentals.com","libertymgt.net","www.libertymgt.net","kwsanantonio.com","www.kwsanantonio.com","rothrockrealty.com","www.rothrockrealty.com"]);
function approved(input:string){
 const u=new URL(input);
 if(u.protocol!=="https:"||u.username||u.password||u.port||!hosts.has(u.hostname)||u.href.length>2048)throw new Error("Unsupported listing host");
 u.hash="";
 return u;
}
Deno.serve(async(req)=>{
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers:cors});
 if(req.method!=="POST"||req.headers.get("origin")!==origin)return respond({error:"Forbidden"},403);
 try{
  const auth=req.headers.get("authorization")||"";
  if(!auth.startsWith("Bearer "))return respond({error:"Sign in first"},401);
  const client=createClient(Deno.env.get("SUPABASE_URL")!,Deno.env.get("SUPABASE_ANON_KEY")!,{global:{headers:{Authorization:auth}}});
  const {data,error}=await client.auth.getUser(auth.slice(7));
  if(error||!data.user)return respond({error:"Sign in first"},401);
  const {data:member,error:membershipError}=await client.from("hh_members").select("room_id").eq("user_id",data.user.id).limit(1);
  if(membershipError||!member?.length)return respond({error:"Join a hunt first"},403);
  const raw=await req.text();
  if(raw.length>4096)return respond({error:"Invalid request"},400);
  const {url}=JSON.parse(raw);
  let target=approved(url);
  const signal=AbortSignal.timeout(9000);
  let response:Response|undefined;
  for(let n=0;n<4;n++){
    response=await fetch(target,{redirect:"manual",signal,headers:{"Accept":"text/html,application/xhtml+xml"}});
    if(response.status>=300&&response.status<400){
      const location=response.headers.get("location");
      await response.body?.cancel();
      if(!location)return respond({error:"Redirect unavailable"},422);
      target=approved(new URL(location,target).href);
      response=undefined;continue;
    }
    break;
  }
  if(!response||!response.ok||!/text\/html|application\/xhtml\+xml/i.test(response.headers.get("content-type")||"")){
    await response?.body?.cancel();return respond({error:"Listing not accessible. Paste its details instead."},422);
  }
  const reader=response.body?.getReader();
  if(!reader)return respond({error:"Empty listing"},422);
  const decoder=new TextDecoder();
  let size=0,html="";
  try{
    while(true){const {done,value}=await reader.read();if(done)break;size+=value.length;if(size>2_500_000){await reader.cancel();return respond({error:"Listing response too large"},422)}html+=decoder.decode(value,{stream:true})}
    html+=decoder.decode();
  }finally{reader.releaseLock()}
  return respond({html,url:target.href});
 }catch(_){return respond({error:"Could not read listing. Copy and paste the listing details instead."},422)}
});
