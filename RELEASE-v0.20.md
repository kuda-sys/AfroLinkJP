# AfroLinkJP v0.20 — Account menu & logout

Built from v0.19. No new SQL migration or changes to your SMTP or redirect URL settings are required. Keep the currently deployed Supabase configuration if it differs from the included file.

## Deploy with GitHub Desktop (Windows)
1. Extract the ZIP. Open the inner AfroLinkJP_v0.20 folder.
2. In GitHub Desktop, select the AfroLinkJP repository, then Repository > Show in Explorer.
3. Copy the contents of the extracted AfroLinkJP_v0.20 folder into the repository's existing publishing folder (where index.html currently is). Replace existing files when prompted. Keep the repository's .git folder and any site configuration; do not paste a new outer folder around the website.
4. In GitHub Desktop, review the changes, enter 'v0.20 Account menu and logout' as the summary, Commit to the publishing branch, then Push origin.
5. Once GitHub Pages has deployed the commit, open https://kuda-sys.github.io/AfroLinkJP/ and press Ctrl+F5.
6. Click the avatar in the top right, then Log out. On mobile, tap the same avatar. The menu includes Profile, Edit profile, Settings & privacy and Saved posts. Administration centre is shown only when afj_is_admin returns true. The portal still enforces its own authorization.
7. Request a fresh password reset email and test the dedicated recovery page. Also test signup with a separate email you can access. Do not reuse an old reset link or expose security tokens.

## Changes and scope
- Reuses the existing Supabase signOut method with local scope (the current browser session). A failed sign-out shows an error and allows retry.
- Clears transient profile data, stops local live media via the existing reset path, and resets the route to Home. No database deletion or migration.
- Removes a duplicated email-verification form from the welcome screen. The login uses a single hero layout with a link to the existing dedicated verification page.
- Display/appearance and help/support menu items are not included because those features do not yet have implemented destinations. Existing dedicated recovery and verification controllers are unchanged; their live behavior is not certified by these tests. Do not interpret the mock authentication tests as proof of email delivery or real backend security.

## Testing
See QA-RESULTS-v0.20.json for the Chromium fixture test results. They use a simulated Supabase client and simulated microphone tracks. Real email delivery, production Supabase access, and device-specific behavior still require live testing.
