# AfroLink v0.33 — Marketplace, Messenger & Home Feed Repair
Built from v0.32 (14 December 2026). The original ZIP is unchanged.

## Home repair
Primary afj_posts query no longer waits for profile, reaction, comment, saved-post or following queries. Successful posts render before auxiliary requests and signed media URLs. A primary request failure is shown with Retry. Secondary failures produce a visible warning; likes and saves are not changed while their state is unavailable. Route and account checks prevent late feed data from entering another session. Media failures retain post text. This repairs a reproduced failure pattern, not a verified diagnosis of the live service.

## Marketplace and Messenger
- Responsive marketplace listing grid, keyword/type/location filters, device-local account-scoped saved listings, seller profile and prefilled seller conversation. Existing verification and reporting paths remain. Existing AfroFood route is linked from Marketplace.
- Current database has no listing photo field; grid explicitly shows missing photos. No product-image upload, structured product categories, numeric price range, sold/pending status or server-synced marketplace saves in this release.
- Messenger-style inbox, search, activity ordering, unread indicators, conversation styling and per-thread session draft retention. Existing message request and send RPCs remain. No new calls, attachments, real-time delivery receipts, or push service.

## Testing
54/54 existing v0.32 browser regression checks and 16/16 new browser checks passed with simulated backend. The new suite injects permission failures in auxiliary and primary feed queries, and a rejected signed media URL. Test results in QA-RESULTS-v0.32.json (rerun on v0.33) and QA-RESULTS-v0.33.json. Physical Android device and live Supabase not tested.
## Install / rollback
Extract ZIP. Keep a copy of current web root and deployed supabase-config.js. Use the existing v0.32 setup and config; no SQL migration required. Test locally using START-AFROLINKJP.bat or an HTTP server; do not run old SQL migrations just to install v0.33. If deploying after testing, copy the extracted application's contents over the GitHub Pages working tree, preserving actual Supabase configuration, then commit and push. Hard refresh after deployment. Roll back by restoring the v0.32 web root if needed.
If posts remain absent, note the exact displayed error and inspect the authenticated request to afj_posts in browser DevTools Network. Check Supabase RLS and project configuration; do not disable RLS or change public/secret keys to work around a failure. No live backend or deployment changed.
