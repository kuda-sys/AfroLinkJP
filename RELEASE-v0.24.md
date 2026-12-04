# AfroLinkJP v0.24 — Nearby Discovery: 12-hour visibility and mobile carousel

Built directly from v0.23. v0.22 remains the approved stable rollback checkpoint. The Live Communities controller, SQL, authentication, email and other unrelated functionality are unchanged.

## Changes
- People Close to You appears directly below Stories on Home when the desktop right sidebar is hidden (viewport up to 1120px). Horizontally scrolling circular avatars show name, approximate distance band, and elapsed time since the last successful location update. See all opens Discover. Tap a member to open their profile.
- Desktop Home and Discover show the same elapsed-time labels: Just now, N minutes ago, N hours ago. Location age is not online status. Distances refer to last known locations, not necessarily current physical positions.
- The 100 km radius, 30-result cap, closest distance-band-first ordering (shared interests then ID within each band), 60-second visible-page refresh and 55-second server update throttle are retained.
- New Nearby opt-ins authorize a 12-hour visibility window. Existing opt-ins retain their original five-minute window until members explicitly select Settings > Privacy > Location > Enable 12-hour visibility. Opt-in is per account. No member is automatically granted the expanded window by the migration.
- The new query excludes locations at or beyond each member's consented validity window; returns only elapsed whole minutes, distance bands and existing public profile fields. Raw coordinates and exact timestamps remain unavailable through the query. It preserves v0.22 authentication, confirmed account, hold and private account exclusions. Turning off discovery deletes the saved location and clears consent. No new travel history or background tracking is introduced.
- Only one latest location is stored. The 12-hour window governs visibility, not automatic deletion of stale database rows. Browser throttling, closed tabs, and revoked permissions can prevent new updates. Cached results are cleared when the page is hidden or the account changes; other visible clients refresh approximately once a minute, so removal can take until their next refresh.

## Install (existing v0.23)
1. Back up live Supabase data and media and keep your existing release. Run only `supabase/NEARBY-v0.24.sql` in Supabase SQL Editor. Stop on errors. The migration is transactional and additive (one consent column and two new RPCs, plus the existing toggle replacement). The old query remains available to the v0.23 frontend. No live database migration has been executed by the developer.
2. Extract the v0.24 ZIP and copy the contents of `AfroLinkJP_v0.24` into the existing GitHub Pages publishing folder. Preserve the working `supabase-config.js`. Commit and push. Refresh after deployment.
3. Do not change Brevo, verification email settings, redirect URLs or the v0.23 live migration. If you have not installed v0.23, install its SQL first.
4. On each test account, go to Settings > Privacy > Location and opt into the 12-hour visibility. Allow device location. Test the mobile Home carousel, See all, and the desktop and Discover labels using two different accounts within 100 km. Close the second account and check it still appears after five minutes, with a last-known timestamp. Test expiry after 12 hours and disabling discovery. Other clients may take until the next refresh to reflect an opt-out.

## Tests
23/23 Chromium browser fixture regression tests passed (including the new carousel, desktop visibility, timestamp rendering, 12-hour and legacy five-minute client filtering, navigation, opt-out, existing dating/media/community and logout functionality). Mock Supabase and location data were used. Real database execution, real-device timing, and live remote audio/video are not verified. See QA-RESULTS-v0.24-regression.json.

## Rollback
Restore the v0.23 frontend if needed. Its original five-minute nearby query is still available. The new column and RPCs can remain installed; restoring frontend files does not undo database changes. Do not restore or delete production data casually. v0.22 remains the approved stable checkpoint.
