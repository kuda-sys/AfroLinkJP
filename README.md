# AfroLinkJP v0.14 — Audit & Stability Release

This package is an incremental stability update based on the supplied v0.13 Live-Community build. It preserves the existing application, visual assets, account layer, Stories, Nearby Discovery, community-room prototype and historical database migrations.

## Current release notes

- Corrected authentication event handling so token refreshes do not force navigation to Home, removed the duplicate initial-session lookup, and restored a valid saved route on initial session recovery.
- Corrected profile upload button targeting, global search routing, invalid saved-route fallback and the Live-Community active navigation state.
- Hardened feed, profile, comment, message, story and toast rendering against unsafe user-generated HTML; media URLs are restricted to supported protocols in the relevant renderers.
- Improved Live-Community camera/microphone state handling, duplicate-camera prevention, Realtime payload validation, presence reporting and cleanup on sign-out/page exit.
- Made Live-Community category filters functional and labelled hardcoded community totals as preview/sample data.
- Corrected Nearby Discovery feedback when the server-side 15-minute location throttle returns `false`.
- Added `supabase/v0.14-stability-fixes.sql` for the anonymous community-directory helper permission and consistent membership approval timestamps. This migration must be run manually after the earlier migrations.
- Added `AUDIT-REPORT-v0.14.md` and `QA-TEST-PLAN-v0.14.md` with findings, validation limits and manual release checks.

## Important validation boundary

JavaScript syntax and static asset/markup checks are performed for this package. Live Supabase authentication, SQL execution, browser permission flows, multi-account Realtime authorization and full desktop/mobile interaction still require testing against the owner's active Supabase project and deployment. The Live-Community camera remains a local preview; it is not remote video broadcasting. Realtime room membership authorization and persistent chat are not yet implemented.

## Version naming

The supplied archive contained a top-level folder named `AfroLinkJP_v0.11` even though its changelog and application title identified v0.13. This release corrects the package folder name to `AfroLinkJP_v0.14`. Earlier version headings below describe when those features were first introduced, not the current package version.

## Historical Stage 2 account setup (originally introduced in v0.06)

This release is built incrementally on v0.05. The existing navy visual identity, responsive home layout, five-card Stories rail, member profile-wall structure, community images, feed and section navigation are retained.

### Stage 2 functionality

- Email/password registration with email verification.
- Email/password sign-in and sign-out.
- Forgot-password email and password recovery.
- Supabase Auth session persistence in the browser.
- Automatic member profile and private settings row on account creation.
- Profile editing: display name, country of origin, prefecture, bio and interests.
- Profile avatar and cover uploads to Supabase Storage.
- Basic account preferences for private-account intent and email updates.
- Row Level Security for member profiles, private settings and profile-media uploads.
- Demo mode remains available when the Supabase configuration has not yet been filled in.

## 1. Create a Supabase project

1. Create a project at https://supabase.com/dashboard.
2. Open **Project Settings → API** (or API Keys).
3. Copy the **Project URL** and the **publishable key** (or legacy `anon` key).
4. Open `supabase-config.js` and replace the two placeholders:

```js
window.AFROLINK_SUPABASE_URL = "https://YOUR-PROJECT-REF.supabase.co";
window.AFROLINK_SUPABASE_ANON_KEY = "YOUR_PUBLIC_PUBLISHABLE_OR_ANON_KEY";
```

The publishable/anon key is designed for browser use when Row Level Security is enabled. Never use a `service_role` or secret key in this file.

## 2. Create the database and storage policies

1. In the Supabase Dashboard, open **SQL Editor**.
2. Open `supabase/schema.sql` from this package.
3. Copy its full contents into a new SQL query and run it.
4. Confirm that `profiles`, `user_settings` and the `profile-media` storage bucket exist.

The SQL creates an auth trigger to create a profile/settings row for new members and sets Row Level Security policies. Authenticated members can read profiles; each member can insert/update only their own profile and settings. Profile media is publicly readable, while uploads/updates/deletes are restricted to the owner's UUID folder.

## 3. Enable email verification and configure redirects

In Supabase Dashboard:

1. Go to **Authentication → Providers → Email** and ensure email/password sign-up is enabled.
2. Keep **Confirm email** enabled.
3. Go to **Authentication → URL Configuration**.
4. Set **Site URL** to your deployed GitHub Pages URL, e.g. `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/`.
5. Add the same URL and a matching wildcard path to **Redirect URLs**, e.g. `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/**`.
6. Configure a custom SMTP provider before public launch. Default email sending is intended for testing and may be rate-limited.

The app sends email confirmation and password-reset redirects back to the current site URL.

## 4. Deploy to GitHub Pages

Upload the contents of this folder to the repository root. Keep `index.html`, `stage2.js`, `supabase-config.js`, `assets/` and `supabase/` together. Commit and push. GitHub Pages will serve the site as before.

## 5. Test the account flow

- Open the deployed URL and choose **Create an account**.
- Register with an email address you can access.
- Open the verification email and follow the link back to the site.
- Sign in using the verified email and password.
- Open the top-right account control to edit profile details, upload an avatar/cover and save preferences.
- Test **Forgot password** and complete the reset link flow.
- Sign out and verify the site returns to the sign-in screen.

## Important implementation boundaries

- This is a static GitHub Pages frontend connected directly to Supabase using the public publishable/anon key. No secret key is present.
- Real account creation, database writes, email verification and uploads require your own Supabase project and the configuration steps above. They cannot be completed until you supply your project URL and public key.
- Member profiles are readable by signed-in users in this Stage 2 baseline. The `private_account` preference is stored but does not yet enforce private profile visibility; that access logic belongs in the social permissions work in Stage 3.
- The profile-media bucket is public so profile pictures and cover images can display on profile walls. Do not upload sensitive images.
- The existing feed, stories, comments, likes, messages, jobs and marketplace examples remain prototype/demo data. Their persistent social behavior is Stage 3 and later.
- Before launch, add tested pgTAP RLS tests, rate limiting/abuse protections, SMTP, terms/privacy pages, moderation and production security review.


## v0.07 update
This build continues from v0.06 and fixes the password-recovery redirect race. Extract this ZIP into a new folder and serve that folder locally; do not overwrite the v0.06 folder.

## v0.10 — Stories and Nearby Discovery

This is an incremental update from v0.09. It preserves the existing app structure and assets.

### New v0.10 features
- Story records created by signed-in members are stored in Supabase when the v0.10 migration is installed.
- Active stories are shown for 24 hours; the story table query excludes expired records.
- Story viewer advances automatically every 8 seconds and shows a blue circular progress ring around the story owner's avatar, plus a progress bar and pause control.
- The right sidebar is renamed **People Close to You**.
- Nearby Discovery is opt-in. When enabled, the app requests a fresh device location when the member opens the app (browser permission is required).
- Nearby results are returned by a protected Supabase RPC as approximate distance bands, shuffled within each band, and never include coordinates or exact distances.
- A member can disable Nearby Discovery; doing so deletes their saved location.

### Required Supabase setup
1. Open Supabase Dashboard → Database → Extensions and confirm **PostGIS** is enabled in the `extensions` schema. The migration also attempts to enable it there.
2. Open SQL Editor and run `supabase/v0.10-location-stories.sql` once. This is an additive migration; do not rerun `supabase/schema.sql`.
3. Test with at least two separate member accounts, each enabling Nearby Discovery and granting browser location permission.
4. Geolocation requires HTTPS or localhost. It will not work from a `file://` URL.

### Important operational notes
- Location updates are throttled server-side to one per 15 minutes to reduce abuse and location probing. Each app session requests a fresh position, but the server may retain the previous reading if it was updated less than 15 minutes ago.
- Only members who enabled Nearby Discovery and have a location reading from the last 24 hours can appear. Existing `private_account` members are excluded.
- Results are ranked by broad distance band, with random ordering inside each band. Exact nearest-first ordering is intentionally not exposed because repeated distance queries can be abused to infer locations.
- The SQL migration schedules deletion of expired story rows if `pg_cron` is already enabled. Regardless, expired stories are filtered out immediately. Storage-object cleanup should be added to the production maintenance workflow before public launch.
- Existing seeded/demo stories and non-persisted feed content remain demo data. Real member stories require the migration and signed-in Supabase account.
- Story media is stored in a private bucket. The browser receives a signed URL that expires with the story, and Storage access is checked against an active story record.

## v0.11 profile and identity repair
This release is an incremental update from v0.10. It consolidates the two member-avatar bubbles around one shared avatar renderer and one shared profile-wall action. The own-profile wall is identified by explicit navigation state, not by a hard-coded display name. The Stage 2 navigation gate is installed once in both configured and demo modes. No Supabase SQL migration is required for this profile-only update.

To test, sign in with an account that has an uploaded profile photo. Confirm that the top-right and left-side bubbles show the same photo, that either bubble opens the authenticated account's own profile wall, and that **Edit profile** opens the existing account editor. Also test an account with no uploaded photo; both bubbles should show the same initial fallback.
