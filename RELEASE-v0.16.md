# AfroLinkJP v0.16 — Signature UI

## Installation
1. Keep your v0.15 copy. Extract the entire new archive into a separate folder.
2. Back up your Supabase database and storage. If you already installed v0.15, run `supabase/PROFILE-REPAIR-v0.16.sql` in the Supabase SQL Editor. It restores the existing named profile policies, grants and public `profile-media` bucket; it does not delete profile data. Review any custom policies first. If v0.15 was never installed, run `supabase/SETUP-v0.15.sql` first (see its release guide).
3. Close the previous server window, then double-click `START-AFROLINKJP.bat` (Python required). Open http://localhost:5500 and hard refresh (Ctrl+F5).
4. Sign in. Open Profile > Edit profile. Choose a JPG, PNG or WebP file up to 5 MB. Selection automatically uploads and saves it. Watch the persistent status underneath the cover. Repeat for the cover. Reload the page and verify both photos remain.
5. If an error remains, copy the complete status message (Storage upload, Public image URL or Profile database save). Do not send passwords, private keys or service-role credentials.

## Changes
- Profile file inputs now trigger the existing upload controller immediately on change. Fresh object names avoid overwrite conflicts. The profile database response is checked, drafts are preserved, and failed uploads show a stage-specific error. Failed writes attempt to remove the newly uploaded object. Old saved images are not automatically deleted.
- Desktop profile and editor use a wide two-column content layout, larger cover image, follower/following controls and a more spacious editor. Responsive on mobile.
- Home: welcome hero, clearer story/feed sections, cleaner composer and feed cards. Emoji chooser is closed by default, opens from a smiley control, closes after selection or outside click/Escape; comment reaction options are collapsed, with existing reactions visible.
- Dating: redesigned opt-in and discovery, rotating three-photo banner with pause and reduced-motion support, selectable grouped interest chips (existing comma-separated storage format retained), photo selection preview and saved dating profile view. Matching RPC and existing age/gender, interest, distance and block logic retained. No swipe interface. Pausing and deleting dating profiles remain available via My dating profile. Banner photos are reused from the user's existing community image bundle for illustration, not dating member accounts. Confirm rights/consent for promotional use before public release or replace them with licensed images.
- Existing central router and controllers retained. No new navigation override, no new database tables. Remaining prototype-era CSS and renderers are unchanged outside this scope.

## Validation
15/15 isolated Chromium fixture tests passed. Includes file-selection upload for both photo types, bucket failure handling, preservation of draft and saved photo, emoji picker, dating opt-in, interest persistence, saved profile preview, carousel pause, mobile fit, navigation and previous core feature regressions. The Supabase API was mocked. Browser policy blocked real-origin navigation; actual remote media rendering, production Supabase upload, database policy enforcement, real cross-device tests and dating safety remain unverified. The SQL is source-reviewed, not run on your database. This is not a production certification.

References: https://www.apple.com/apple-intelligence/ ; https://www.help.tinder.com/hc/en-us/articles/360046122691-Interests ; https://www.help.tinder.com/hc/en-us/articles/115003339043-Editing-your-profile ; https://supabase.com/docs/guides/storage/security/access-control
