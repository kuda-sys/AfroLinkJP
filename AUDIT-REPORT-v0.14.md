# AfroLinkJP v0.14 — Source Audit & Stability Report

**Baseline:** user-supplied `AfroLinkJP_v0.13_LIVE_COMMUNITY(1).zip`  
**Audit date:** 2026-12-03  
**Release status:** Stability working build; not yet approved for public production

## 1. Scope and integrity

The supplied ZIP passed its archive integrity test. It contains 68 files (73 ZIP entries including directory entries). The archive root was named `AfroLinkJP_v0.11` even though the application title and changelog identify v0.13. The working package root is corrected to `AfroLinkJP_v0.14`.

The audit covered the main HTML application, all standalone JavaScript modules, Supabase browser configuration, the supplied SQL schema/migrations, release documentation, image manifest and packaged assets. The original v0.13 ZIP was not modified. The original asset tree was compared by SHA-256; all supplied asset files remain unchanged in v0.14.

## 2. Corrections implemented

### Authentication and account layer

- Removed the second manual `getSession()` call. Supabase v2's `onAuthStateChange` `INITIAL_SESSION` event is the single initial-session entry point, avoiding duplicate profile/settings loads.
- Token refresh events no longer force navigation to Home or reload profile/settings data.
- A valid saved route is restored on initial session recovery; a newly authenticated sign-in still starts at Home.
- Profile/settings loading failures are caught and logged so a transient backend error does not leave the authenticated application hidden.
- Sign-out now relies on the auth-state event to clear session state and notify dependent modules.
- Fixed the upload-button lookup to match the actual `.pe-photo-copy` / `.pe-upload-button` markup.
- Profile media URLs are limited to HTTP(S) before use in profile UI.

### Navigation and search

- Global header search now writes to Discover's `discoverQuery` and `discoverSearch` state/input instead of looking for the non-existent `peopleSearch` element.
- The Live-Community menu item is highlighted while the legacy internal `Communities` route is active.
- Invalid saved route values now fall back to Home instead of being passed to the section renderer.

### Live-Community

- Camera activation is guarded against duplicate streams and concurrent permission prompts.
- A camera permission request that resolves after the user leaves or changes rooms has its tracks stopped instead of leaving a detached stream running.
- Local camera/microphone tracks and Realtime channels are cleaned up on leave, sign-out and page exit; a room restored from the browser back-forward cache attempts to reconnect its channel.
- Realtime callbacks verify that their channel and room are still current before updating UI.
- Incoming chat payloads are validated, names/text are length-limited, transient history is capped, and reaction emoji are allow-listed.
- Chat and reaction names are escaped before rendering; chat messages use an escaped renderer.
- Presence starts at zero rather than displaying a fabricated member.
- Mic/camera controls no longer claim to be active before a local media stream exists.
- Category filters are functional and search includes community keywords/location terms.
- Hardcoded member totals are labelled as sample preview data. Room labels now describe a preview rather than implying that remote video broadcasting is active.

### Rendering and user-generated content

- Feed post names, locations, timestamps and text are escaped; media URLs are validated before rendering.
- Profile display fields, bios, cover/avatar URLs and story highlights are escaped/validated.
- Comment author, body and time are escaped.
- Prototype inbox names and message bodies are escaped.
- Story names, captions and media URLs are escaped/validated; story navigation arguments are encoded safely.
- Avatar fallback initials are escaped and background colours are restricted to hex values.
- Toast content is inserted as text rather than interpreted as HTML.
- Nearby Discovery status messages are escaped before insertion into the page.

### Nearby Discovery and SQL

- The client now handles the documented boolean `false` return from `afrolink_update_my_location`, which represents the server-side 15-minute throttle, rather than claiming that a location write succeeded.
- Added `supabase/v0.14-stability-fixes.sql`. It grants the anonymous role only the read-only membership predicate needed by the public community directory policy, and maintains `approved_at` timestamps consistently for approved/pending community memberships.

## 3. Static verification results

| Check | Result |
|---|---|
| ZIP archive integrity | Passed |
| JavaScript syntax — inline app | Passed with Node.js `--check` |
| JavaScript syntax — `stage2.js` | Passed |
| JavaScript syntax — `stage3.js` | Passed |
| JavaScript syntax — `live-community.js` | Passed |
| HTML parsing | Passed using Python HTML parser |
| Duplicate static HTML IDs | None found (14 static IDs checked) |
| Explicit local asset references | 19 checked; none missing |
| Local JavaScript references | All present |
| CSS parsing | 492 top-level rules; no parser errors |
| Community asset manifest | Valid JSON |
| Raster image integrity | 49 images checked; none invalid |
| Original packaged assets | All preserved byte-for-byte |
| Supabase browser configuration | Project URL and public publishable key are present; no service-role/secret key value was found in the configuration |

## 4. Findings deliberately not represented as fixed

These remain real development tasks and must not be mistaken for completed functionality:

1. **Live-Community database integration:** the current directory cards and community descriptions are still sample data. The `communities` and `community_members` tables are not yet queried by the UI.
2. **Realtime authorization:** room channels are not yet protected by database-backed community membership/role authorization. Requiring a signed-in user in the client is not a substitute for server-side authorization. This must be resolved before public launch.
3. **Persistent chat:** Live-Community chat is Supabase Realtime broadcast only; it is transient and has no durable message history or moderation pipeline.
4. **Remote video:** camera/microphone functionality is a local browser preview only. Production multi-user video requires a secure LiveKit token endpoint and media connection.
5. **Social feed persistence:** posts, likes, comments, saves, follows and joins still use client-side/demo state in this release.
6. **Other section data:** Messages, Jobs, Market, Business, Dating, Events and Food remain prototype/sample workflows where indicated in the UI.
7. **Privacy enforcement:** the `private_account` setting is stored but does not yet enforce private profile visibility across the product. Nearby Discovery currently excludes private accounts, but that does not implement global private-profile access rules.
8. **Media lifecycle:** failed multi-step story/profile uploads can leave orphaned objects; expired story media needs a scheduled cleanup process.
9. **CSS maintenance:** the main HTML contains a large accumulated stylesheet. Static parsing found 40 repeated selector groups among 492 top-level CSS rules (including repeated `.topin`, `.layout`, `.storylist`, `.story`, `.btn`, `.soft`, `.toast` and `.modal` rules). These should be consolidated in a separate visual-regression-controlled pass, not blindly removed during stability repairs.
10. **Remaining dynamic HTML sinks:** some `innerHTML` render paths remain. The high-risk user-generated text paths listed above were hardened, but the complete UI should receive a further sink-by-sink security review as the data models become live.

## 5. Checks not completed in this environment

- Browser automation could not be run: the available Chromium runtime returned `ERR_BLOCKED_BY_ADMINISTRATOR` for both localhost and file-based page navigation.
- The v0.14 SQL migration was not executed against the live Supabase project. No claim is made that the SQL has been applied or that the live database matches the packaged migrations.
- No real sign-up/sign-in/password-reset, profile upload, GPS permission, two-account chat, mobile Safari/Chrome, or multi-user concurrency test was completed.
- No live Supabase health check was performed as part of this source package build.

## 6. Required next validation steps

1. Confirm the Supabase project is active and responsive.
2. Confirm that the existing `schema.sql`, v0.10 and v0.12 migrations have already been applied. Do not rerun the original schema just to test v0.14.
3. Review and then run `supabase/v0.14-stability-fixes.sql` once, after the prerequisites are confirmed.
4. Run the manual test plan in `QA-TEST-PLAN-v0.14.md` against the deployed app with two separate test accounts.
5. Review Realtime authorization and community membership policies before enabling public room access.
6. Only after those checks should the release be considered for public production.

## 7. Release decision

**v0.14 is a stability working build, not a production-ready release.** The highest-priority source-level defects identified in the first pass have been corrected, while larger backend integrations, authorization, SQL execution and real browser testing remain explicit follow-up work.
