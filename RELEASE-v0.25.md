# AfroLinkJP v0.25 — Standard Nearby visibility

Built from v0.24. The 12-hour last-known-location display is now the standard behavior for every member who enables Nearby Discovery. There is no separate 12-hour activation button or five-minute legacy mode. Existing enabled test accounts automatically use the new duration. New members get the same duration when they grant permission and enable Nearby Discovery. Accounts with discovery disabled remain disabled; the browser's permission prompt is not bypassed. Privacy settings explain the duration and retain the off switch, which deletes the saved location.

The 100 km radius, distance bands, timestamp labels, one-minute foreground updates, mobile carousel and other application features are unchanged. Only the latest location is stored; this is not encounter history or a claim of current presence. Stale locations older than 12 hours are excluded from results.

## Install
1. Back up the live database and media. Run `supabase/NEARBY-v0.25.sql` in Supabase SQL Editor. It works after v0.22 whether or not v0.24's Nearby migration has already run. It is transactional and retains existing RPC names and the compatibility flag; it does not switch on discovery for disabled accounts. Earlier feature migrations, including v0.23 Live Communities, are still required if not installed.
2. Deploy the contents of this release to GitHub Pages, preserving your working `supabase-config.js`. Refresh the site.
3. Existing enabled test accounts need no settings change. For a new account, allow Nearby Discovery and browser location permission once. Check that a member's last known location remains visible after 5 minutes and expires at 12 hours. Disable discovery to verify removal.

## Validation
24/24 Chromium browser fixture tests passed, including a test for a legacy enabled account with extended visibility false, the 12-hour display boundary and the absence of a separate duration activation. JavaScript syntax checked. The SQL has not been executed against the live Supabase project. No changes to authentication, email, dating or Live Communities. The v0.22 stable archive is untouched.
