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
