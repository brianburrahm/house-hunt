# House Hunt

A mobile-friendly rental shortlist with six starter listings, independent B/Alex votes, comments, listing links, fees, deposit, and tour status. Prices are research snapshots, not live quotes.

## Publish
In Settings → Pages, select Deploy from a branch, then main and / (root), and Save. Expected URL: https://brianburrahm.github.io/house-hunt/ . Preview mode stores data in the current browser only.

## Shared workspace
1. Create or use a Supabase project. Run setup.sql once in its SQL editor. Enable email/password authentication and set the Site URL and allowed redirect URL to the published Pages URL.
2. In House Hunt, open Connect shared workspace and enter your project's URL and its publishable/anon key. Never use a secret or service-role key.
3. Create your own account, confirm email if required, sign in, select your name, and start a hunt. Send the private invite link to your partner.
4. Your partner opens the invite, creates their own account, signs in and chooses the other name, then joins the hunt. Keep the invite private; it grants the holder the ability to claim an unoccupied seat. Reopen the invite if email confirmation clears it.
5. Use Refresh or wait for the 12-second polling cycle to see shared changes.

The public source includes only initial publicly advertised listings. Shared events are stored in Supabase with row-level security. Preview data does not migrate into a shared room. Listing details and availability must be verified with the landlord. End-to-end deployment and database integration require testing after configuration.


## Listing import and shared photos

- Paste the original HTTPS listing URL and choose **Import listing details**. The app attempts to read public structured data and listing text. Verify every populated field; an advertised range or stale promotion may be misleading.
- If a site blocks access, copy the property facts from the listing into the text box and choose **Fill from pasted text**.
- Paste a direct HTTPS image URL to preview it, or upload a photo/screenshot. Uploaded photos are compressed to small thumbnails and stored inside the existing private event record, so both members can see them without a database migration. Some image formats (including HEIC) may not decode on all browsers; use a JPG/PNG screenshot if needed.
- Optional automatic import backend: in Supabase Dashboard → Edge Functions, create a function named exactly `listing-import` using the editor, replace its index.ts with `supabase/functions/listing-import/index.ts`, then deploy. The function verifies the signed-in user and hunt membership and accepts only explicit approved rental-site HTTPS hosts. No service-role key or additional SQL is required. Sites may still refuse automated requests; use the paste-text fallback. The backend must be deployed and tested before URL import from browser-blocked sites is expected to work.
