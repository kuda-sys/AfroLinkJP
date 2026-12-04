# AfroLinkJP v0.22 — Gallery & Nearby Discovery

## Install in order
1. Keep a backup of your current website and database. In Supabase SQL Editor, run `supabase/NEARBY-v0.22.sql` (also provided separately). It replaces the Nearby functions and adds an RLS-protected dating gallery preview function. Existing v0.21 records are retained. Stop if any SQL error occurs.
2. Extract the ZIP, open the inner folder, and copy its contents over your current GitHub Pages publishing folder. Keep your existing working `supabase-config.js` if it differs. Commit and push in GitHub Desktop, then hard refresh the site.
3. No changes to Brevo, authentication templates or redirect URLs are required.

## Changes
- Two-column discovery cards, circular dating avatar, separate gallery cover (newest eligible gallery photo, falling back to dating profile photo), interest and preference chips, compact profile header.
- Square previews for Home posts, profile media and dating gallery; no re-encoding. Full photo/video opens in a blurred overlay with zoom animation, Back and Escape dismissal; browser Back preserves page. Reduced-motion preference supported.
- Settings > Privacy > Location is the only location control area. Home and Discover show nearby member results or a short empty state.
- Existing opt-in is retained; automatic location acquisition and nearby refresh about every 60 seconds while the page is visible, subject to permission and browser scheduling. A 55-second database write throttle applies. Only locations updated in the last five minutes appear in Nearby. Disabling deletes the latest location; no encounter history. Existing dating matching logic is unchanged. The database retains a single latest location until replaced or deleted. Distance bands extend to 100 km, closest band first; shared interests and stable ID order within bands. Maximum 30 results. Exact coordinates are not returned; approximate proximity can still reveal information about a person's movements. No background tracking or guaranteed detection of people passed between updates.
- Existing media editor, storage formats and authentication kept intact.

## Validation
21 browser fixture checks passed with a mock backend, including prior regressions, two-column cards, viewer navigation, and moved location settings. SQL not executed against a live database. Real device geolocation, minute-by-minute scheduling, actual photo rendering and live RLS still require live validation. Test with two opted-in accounts and a foreground mobile browser. Browser background throttling means one-minute tracking cannot be guaranteed while locked or hidden.
