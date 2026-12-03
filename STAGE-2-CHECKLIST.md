# Stage 2 implementation checklist

> Historical checklist retained for reference. v0.14 confirms that the browser configuration file contains a Supabase project URL and a public publishable key; it does not independently verify the live project's schema, Auth redirect settings, SMTP configuration, or end-to-end account flows. Do not rerun the original schema merely to clear this checklist.

## Built in v0.06
- [x] Supabase browser client integration (public key only)
- [x] Email/password registration
- [x] Email confirmation redirect
- [x] Password sign-in and sign-out
- [x] Password reset email and recovery update
- [x] Session persistence and sign-in gate when configured
- [x] Automatic profile/settings row creation trigger
- [x] Profile editor and database persistence
- [x] Avatar and cover upload to Storage
- [x] Account preference storage
- [x] Row Level Security policies and storage folder policies
- [x] GitHub Pages and Supabase setup guide

## Requires your Supabase project
- [x] Project URL and public publishable key are present in `supabase-config.js` (live validity still requires a successful connection)
- [ ] Run `supabase/schema.sql`
- [ ] Enable email confirmations
- [ ] Configure Site URL and Redirect URLs for your GitHub Pages address
- [ ] Configure SMTP for reliable production email delivery
- [ ] Create a test member and verify signup, sign-in, reset, profile update, uploads and sign-out

## Deferred to later stages
- [ ] Private-account enforcement and follow/request permissions (Stage 3)
- [ ] Persistent posts, stories, reactions and comments (Stage 3)
- [ ] Real-time messaging and notification delivery (Stage 4)
- [ ] Dedicated section data models and workflows (Stage 5)
- [ ] Production security, moderation and load testing (Stage 6)
