# AfroLinkJP v0.31 — Social Experience
2026-12-14 | Private integration candidate, built from supplied v0.30 Core ZIP.

## Changes
- Profiles: cover and avatar full-photo access, overlapping identity, follow/message actions, owner add-story/edit controls, overflow menu, Posts/About/Photos/Videos navigation, intro and composer. Queries up to 100 posts directly for selected author, rather than relying exclusively on the global 100-post window. Existing media gallery pagination is retained.
- Stories: existing photo upload and 24-hour expiry retained; segmented progress, tap regions, keyboard arrows/Escape, explicit pause and cross-author traversal, and in-session seen/unseen rings. Seen state is local and cleared on account/session reset; no cross-device views or receipts. Photo-only backend unchanged.
- Discover: member cards, search, Everyone/Suggestions/Following filters; Suggestions means non-followed accounts from the existing bounded member list, not personalized ranking. Existing opt-in Nearby controller and settings preserved.
- Notifications: actor avatars, action icons, grouped new/earlier sections, all/unread filters, refresh, bounded count badge, immediate read-state updates after successful database write. Existing polling and v0.28 notification schema retained. Count reflects fetched 100 notifications, not a global exact unread count.
- Live video controller, video styles, community controller, database scripts and Supabase config are unchanged. Dating controller unchanged; shared general styles and routes retained.

## Install and test
1. Keep v0.30 and v0.29 archives unchanged. Extract into a separate directory.
2. For isolated testing use a staging Supabase project configured with public frontend credentials. No new SQL migration is required for an existing working v0.30 backend. Do not change email settings or deploy automatically.
3. Use the existing local launcher / localhost server. Check sign-in, profile switching, story creation/viewing, notifications with two users, Nearby opt-out, and Live navigation.
4. Rollback: restore v0.30 frontend. No database changes to reverse.

## Verification
17 JavaScript/inline scripts passed Node syntax checks. 40/40 Chromium fixture checks passed (including the 22 v0.30 checks and 18 new checks). Tests used simulated Supabase, local generated video and a 390x844 viewport; no real Supabase, real Android, full visual audit, production load or native APK validation was performed. Test fixture does not establish policy enforcement, server-side privacy or real multi-user delivery.
See tests/v031_social_browser.py and QA-RESULTS-v0.31.json. Earlier QA files are historical.
Next milestone: v0.32 TikTok-style playback and interactions, with measured device performance still pending.
