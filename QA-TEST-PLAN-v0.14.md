# AfroLinkJP v0.14 — Manual QA Test Plan

Run these checks after deploying the v0.14 files to a test/staging URL and confirming the Supabase project is active. Use two separate test accounts for multi-user checks. Do not use real member data for testing.

## A. Authentication and session restoration

- [ ] Sign in with test account A.
- [ ] Navigate to Discover, then Live-Community, then Messages.
- [ ] Refresh the browser. Confirm the last valid section is restored.
- [ ] Leave the tab idle until an auth token refresh occurs. Confirm the current section does not jump to Home.
- [ ] Open a new tab with the same session. Confirm the application loads without duplicate profile creation or repeated loading.
- [ ] Sign out from the account editor while on a non-Home page. Confirm the auth screen appears and local camera/mic are stopped if a room was open.
- [ ] Sign in again. Confirm the new sign-in starts at Home.
- [ ] Test forgot-password and password-recovery links.
- [ ] Temporarily pause/disable the backend in a staging project and confirm the login error is readable rather than a blank page; restore the project afterwards.

## B. Profile editor and media

- [ ] Save display name, country, prefecture, bio and interests.
- [ ] Upload JPG, PNG and WebP avatar/cover images under 5 MB.
- [ ] Confirm the correct upload button shows Uploading… and returns to its normal label after success or failure.
- [ ] Reject files over 5 MB and unsupported MIME types.
- [ ] Confirm the uploaded avatar appears in both profile bubbles and the own-profile page.
- [ ] Confirm the profile cover and avatar still load after a full refresh.

## C. Search and navigation

- [ ] Use the global header search for a known member/community keyword.
- [ ] Confirm it opens Discover, retains the query and filters the visible results.
- [ ] Test Discover's own search and all three tabs.
- [ ] Open Live-Community from desktop and mobile navigation. Confirm the active desktop menu item is highlighted.
- [ ] Use browser Back and Forward across Home, Discover and Live-Community.
- [ ] Manually set an invalid `afj_current_page` value in session storage and reload; confirm the app falls back to Home.

## D. Live-Community room and local media

- [ ] Open each of the six community preview cards.
- [ ] Test every category filter and the text search together.
- [ ] Confirm sample counts are labelled as preview data.
- [ ] Confirm the initial presence count is zero until Realtime presence syncs.
- [ ] Enter with account A and account B in separate browsers; confirm chat and presence work as currently configured.
- [ ] Send text containing `<script>`, HTML tags, quotes and emoji. Confirm it displays as text and does not execute markup.
- [ ] Send reactions and confirm only the four supported emoji are displayed.
- [ ] Start the camera preview; confirm only one video element appears.
- [ ] Toggle mic/camera, leave the room, sign out and close/reopen the tab. Confirm camera/mic indicator stops and browser permission indicator turns off.
- [ ] Click Leave while the camera permission prompt is still open; if permission is later granted, confirm the stream is immediately stopped.
- [ ] Disconnect the network while in the room. Confirm the UI indicates the channel is offline and does not claim that messages were delivered.

## E. Nearby Discovery and Stories

- [ ] Enable Nearby Discovery with account A and grant browser location permission.
- [ ] Confirm only approximate distance bands are displayed; no coordinates appear in the UI.
- [ ] Trigger a second location update inside 15 minutes. Confirm the UI explains the server throttle instead of claiming a new write occurred.
- [ ] Disable Nearby Discovery and confirm the stored location is deleted by the RPC.
- [ ] Upload a JPG, PNG and WebP story and confirm it appears after refresh.
- [ ] Reject unsupported story types and files over 15 MB.
- [ ] Confirm story captions containing HTML display as text.
- [ ] Confirm expired stories are excluded. Verify the separate storage cleanup process is still pending until implemented.

## F. Database migration checks

After confirming the earlier migrations are installed, run `supabase/v0.14-stability-fixes.sql` once.

- [ ] Confirm anonymous users can read public/discoverable community directory rows without a function-permission error.
- [ ] Confirm anonymous users cannot read community membership rows.
- [ ] Confirm a public community join creates an approved membership with `approved_at` populated.
- [ ] Confirm a private community join creates a pending membership with `approved_at` null.
- [ ] Confirm moderator approval populates `approved_at`.
- [ ] Confirm users cannot assign themselves owner/admin/moderator roles.
- [ ] Confirm private/non-discoverable community rows are not exposed to unauthorized users.

## G. Release blockers

- [ ] Realtime channel authorization is enforced server-side using membership/role policies.
- [ ] Persistent moderated community messages are implemented and tested.
- [ ] LiveKit token endpoint and remote video are implemented and tested, or the product remains clearly labelled as preview/local camera.
- [ ] Private-account visibility is enforced across all profile and discovery surfaces.
- [ ] Desktop and mobile layouts are checked at narrow and wide breakpoints.
- [ ] Keyboard navigation, focus visibility, labels and contrast are checked.
- [ ] Security review covers all dynamic HTML insertion paths and all Supabase RLS/storage policies.
