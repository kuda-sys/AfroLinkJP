## v0.36 — Integration & Reliability

- Home ranking/story fault isolation and bounded media preparation.
- Live optional metadata fault tolerance and safe unavailable controls.
- Messenger polling and superseded response protection.
- Keyboard focus, reduced motion and long text wrapping.
- 80 simulated/unit checks passed; no new SQL.

## v0.35 — Dating Experience
Photo-first dating discovery, explicit Like/Pass, undo, mutual matches, sent likes and dedicated navigation. Existing backend unchanged.

## v0.34 — Independent feed recommendations (2026-12-14)

Separate local Home and For You rankers, feed preferences, optional activity learning, chronological modes and retained Home retrieval repair. See RELEASE-v0.34.md.

## v0.33 — Marketplace, Messenger & Home Feed Repair (2026-12-14)

See RELEASE-v0.33.md for implementation, test results and limitations.

## v0.32 — Live Video Experience
- Bounded playback recovery, creator follow, return-to-video state, long-press options, session feedback and video-only composer.
- 54/54 simulated browser checks passed. Existing WebRTC pilot unchanged. See RELEASE-v0.32.md.

## v0.31 — Social Experience
- Redesigned profiles, Stories, Discover and notifications; preserved Live navigation and existing database.
- 40/40 simulated browser checks passed. See RELEASE-v0.31.md.

## v0.25 — Standard Nearby visibility
- 12-hour last-known visibility is built in for all Nearby participants, with no separate duration switch.
- Existing opt-out and location permission preserved.

## v0.23 — Live Communities Foundation (pilot)
- Added four-participant WebRTC live rooms with independent microphone and camera controls.
- Added authenticated signaling and room leases; existing community membership and chat preserved.
- Local browser regression passed; live media and SQL validation pending.

## v0.21 — Creative Studio & Dating Spaces
- Shared crop/filter/trim editor, cleaner post menu, profile Photos/Videos tabs.
- Opt-in dating directory, gallery and isolated messaging. Additive SQL migration.

## v0.20 — Account menu & logout
- Profile dropdown on desktop and mobile with real account routes and local-session logout.
- Removed duplicated verification form from login page; dedicated verification/recovery URLs retained.
- Existing database schema and SMTP configuration unchanged.

## v0.18 — Auth Flow & Welcome UI
- Added dedicated verification and password recovery pages.
- Modernized sign-in and signup experience.
- Added smooth post-action instruction states and rotating hero banners.

# v0.15 — Connected Features

Persistent signed-in feature routes; repaired storage setup; improved navigation, media, comments, replies, reactions, internal sharing, location diagnostics, communities, messages, publisher verification, listings, dating opt-in and profiles. See RELEASE-v0.15.md for scope and unverified backend limitations.

# v0.14 — Core Reconstruction (2026-12-03)

- Independent rebuild from original v0.13; supersedes earlier v0.14 Audit & Stability candidate.
- Canonical navigation, session isolation, safe media and responsive Nearby repairs.
- Room/media lifecycle fixes, additive migration candidate, Windows local launcher, isolated DOM regression fixture.
- See RELEASE-NOTES-v0.14.md for evidence and remaining live QA blockers.

# AfroLinkJP changelog

## v0.06 — Stage 2: Accounts and database integration
- Incremental build from v0.05; preserved existing brand assets, deep-blue design, responsive layout, five-card stories, profile walls, community media and section navigation.
- Added Supabase JavaScript v2 browser client integration with a separate public config file.
- Added email/password registration with email confirmation, sign-in, sign-out and password recovery/update.
- Added Supabase Auth session persistence and a login gate when a real Supabase project is configured.
- Added member profile and user settings data access.
- Added profile editor for display name, country of origin, prefecture, bio and interests.
- Added profile avatar and cover uploads to a dedicated Storage bucket.
- Added SQL schema, auth-user trigger, Row Level Security policies and storage access policies.
- Added GitHub Pages/Supabase setup and verification checklist.
- Retained demo mode when Supabase credentials are not configured.

## v0.05
- Refined five-card story rail and profile-wall pages with Posts / Saved / Tagged / About tabs.

## v0.04
- Media-first home, large stories, image-rich feed and photo/video composer.

## v0.08 — Profile navigation and interactive home panels
- Built incrementally on the configured v0.07 build; retained Supabase project configuration and existing Stage 2 features.
- Changed the top-right profile control and left member card to open the member's profile wall instead of the account editor.
- Replaced the placeholder Edit Profile message with the working Stage 2 profile editor.
- Connected the authenticated profile wall to saved profile name, country, prefecture, bio, avatar and cover-photo data.
- Synced the authenticated member's avatar into the top-right control and left member card; uses initials only when no avatar is uploaded.
- Made People You May Know avatars and names open member walls, while Follow remains independently clickable.
- Made trending topics clickable and routed them to discovery search.
- Made each upcoming event item clickable and connected it to the AfroEvents section.

## v0.07 — Password recovery fix
- Preserve the password-recovery state before and during Supabase session restoration.
- Prevent INITIAL_SESSION from redirecting recovery users to the home feed.
- Keep the new-password and confirmation form visible until password update succeeds.
- Clean the recovery URL after a successful password update.

## v0.09 — Feed interaction and story rail refinement
- Incremental update from the supplied configured v0.08 archive; retained the existing page structure, visual design, brand assets and Stage 2 files.
- Added a comments panel that lists available comment records and displays newly added comments instead of only incrementing a comment counter.
- Replaced the placeholder Share action with the browser share sheet where supported, with a copy-link fallback.
- Added muted autoplay for feed videos when at least 55% of the video enters the viewport; videos pause when scrolled away.
- Added a visible mute/unmute control while retaining native video controls.
- Reworked stories into a single non-wrapping row. The Add to story tile stays first, the member's own stories appear in one tile, and multiple stories from one member are grouped and browsable.
- Important implementation note: the supplied v0.08 source stores feed posts, comment counts and stories in in-memory demo arrays. The UI refinements do not yet make those records shared/persistent across member accounts. Existing seeded comment counts do not include the underlying comment text in the supplied archive, so those historical comments cannot be reconstructed from this source.

## v0.10 — Stories lifecycle and People Close to You
- Incremental update from v0.09; retained the existing app structure, assets, feed, account layer, and prior interaction refinements.
- Added 24-hour expiry for real member stories through Supabase `expires_at`; expired stories are excluded by the database policy and app query.
- Added an 8-second story viewer with blue circular progress around the story owner's avatar, a progress bar, pause/resume, and automatic advancement.
- Persisted signed-in member photo stories in the new `story-media` bucket and `stories` table when the v0.10 migration is installed.
- Renamed the right sidebar discovery module to People Close to You.
- Added opt-in, permission-based location discovery that requests a fresh position on app session start when enabled.
- Added protected PostGIS location storage and RPCs; location table access is revoked from browser roles, and no coordinates are returned to clients.
- Added coarse distance bands, 24-hour location freshness, a 15-minute server-side update throttle, privacy-account exclusion, and interest-overlap ranking within each distance band.
- Nearby discovery is visible to all members who enable it, subject to their existing private-account setting.
- Added `supabase/v0.10-location-stories.sql` as an additive migration; the original Stage 2 schema is unchanged.
- Validation: JavaScript syntax checks passed for the main inline application, Stage 2 account layer, and v0.10 proximity module. Database execution and multi-account GPS testing still require the user's Supabase project.
- Story media uses a private Storage bucket and expiring signed URLs; the Storage read policy only permits media attached to an active story, and signed URLs are set to expire with the story.

## v0.11 — Profile and identity repair (incremental from v0.10)
- Added one canonical `renderAvatar()` / `syncHeader()` path for the top-right and left-side member avatar bubbles.
- Both bubbles now render the authenticated member's uploaded `profiles.avatar_url`; initials are used only when no avatar has been uploaded or the image fails to load.
- Both bubbles now call the same `App.openMyProfile()` action and open the signed-in member's own profile wall.
- Added an explicit own-profile state rather than inferring ownership from a hard-coded display name (`Kuda Sibanda`). This prevents a mismatch when the authenticated member uses a different display name.
- Kept Edit Profile on the member's own profile wall and routed it through the existing Stage 2 account editor.
- Consolidated `App.go` into one Stage 2 navigation wrapper for configured and demo modes; removed the extra demo-mode wrapper and the post-render DOM patch that competed with the profile renderer.
- No database migration required. Existing Supabase tables, configuration, Stage 3 proximity module, assets and other app sections are retained.

### Verification notes
- JavaScript syntax checks passed for the inline application script and `stage2.js`.
- ZIP integrity and file-preservation checks are performed on the release archive.
- Live avatar display and navigation still require confirmation in the user's browser with a signed-in account; this environment cannot authenticate against the user's Supabase project or inspect their browser session.

## v0.11.1 – Profile avatar synchronization correction
- Removed the hard-coded sample photo from the top-right profile bubble.
- Both profile bubbles now use one shared renderer and the same authenticated profile avatar URL (with auth metadata fallback).
- Added explicit image sizing so the avatar image fills its circular container reliably.
- Exposed a single avatar-sync method for post-auth/profile refreshes.
- This fixes the implementation path; live Supabase account rendering still requires browser verification.

## v0.11.4 — Edit Profile redesign
- Rebuilt the Edit Profile screen with a modern identity preview, grouped profile information, photo management, preferences, and account security cards.
- Added responsive desktop/tablet/mobile layouts and clearer photo-upload actions.
- Preserved existing Supabase profile fields and existing save, upload, preference, password, and sign-out functions.
- UI-only redesign; no database schema or Supabase configuration changes.

## v0.11.5 — Discover page redesign
- Rebuilt Discover as a people-first community exploration experience with a visual hero/search area and clear For you, People, and Communities tabs.
- Added dedicated suggested-member cards with profile-view and follow actions, plus visually distinct community cards with join actions.
- Added unified local search across sample people and communities and responsive desktop/mobile layouts.
- Preserved existing profile, follow, join, navigation and Supabase code; no database migration or backend recommendation engine added.
- Discovery content remains prototype/sample data until live discovery queries are connected.


## v0.11.6 — Navigation simplification and section redesign
- Removed AfroStories, AfroLife and AfroAcademy from the primary navigation and catalog.
- Redesigned Messages into a modern inbox and conversation layout while retaining existing demo chat actions.
- Refreshed Communities, AfroJobs, AfroMarket, AfroBusiness, AfroDating, AfroEvents and AfroFood with a consistent responsive page system.
- Preserved existing page identifiers, content actions, Supabase configuration and remaining navigation destinations.
- Messaging, listings and category content remain prototype/demo interactions where previously indicated.

## v0.11.7 — Navigation history and session restoration
- Added an in-app Back control to the global header (responsive on mobile).
- Added browser Back/Forward navigation for AfroLinkJP page changes using the History API.
- Persisted the current section and scroll position in session storage so a browser-discarded/reloaded tab can return to the last section instead of always opening Home.
- Added page lifecycle handling for pagehide/pageshow without resetting the active section on ordinary tab switches.
- Kept the route in History state rather than the URL hash so Supabase password-recovery/auth callback hashes are not overwritten.
- No Home feed features or Supabase schema changes were made.

## v0.12 — Communities foundation (database migration prepared)
- Added an additive Supabase migration for `communities` and `community_members`.
- Added public/private directory visibility, membership request states, community roles, owner membership creation and RLS policies.
- Added `COMMUNITIES-SETUP.md` with user-run SQL installation and verification steps.
- No application UI or Home feed functionality changed in this foundation package; website integration follows after the migration is confirmed.

## v0.13 — Live-Community experience (2026-11-25)
- Rebranded Communities navigation and discovery to Live-Community.
- Added large responsive community cards with dedicated profile imagery, cover photography, member counts and enter actions.
- Added immersive community-room interface, live chat/reaction/presence hooks using Supabase Realtime, and local camera/microphone preview controls.
- Added `LIVE-COMMUNITY-IMPLEMENTATION.md` documenting TikTok LIVE-inspired features and production LiveKit/Supabase requirements.
- Clarifies that local webcam preview is not yet remote broadcast; production video requires secure server-issued LiveKit tokens and SFU connection.

## v0.16 — Signature UI
- Auto-save avatar and cover on file selection with persistent progress/error reporting and targeted storage/profile repair SQL.
- Wide desktop profile/editor, modern Home layout, compact on-demand emoji and comment reaction pickers.
- Dating rotating illustrative banner, responsive discovery cards, categorized selectable interests, photo preview and saved-profile view.
- 15 isolated browser fixture tests passed; live Supabase validation outstanding.

## v0.17 — Trust & Administration
- Confirmation-code registration, resend, safer profile/settings loading.
- Separate MFA-gated admin console and database enforcement.
- Trusted-publisher screening, reversible moderation, audit logs and member reports.
- Additive migration; live SQL, SMTP and multi-user security tests remain pending.
