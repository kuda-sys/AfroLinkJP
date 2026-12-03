# AfroLinkJP v0.13 — Independent engineering audit

**Baseline:** original `AfroLinkJP_v0.13_LIVE_COMMUNITY(1).zip` (internal root `AfroLinkJP_v0.11`). No application source changed. Review date: 2026-12-03. Do not apply migrations to a production database on the strength of this report alone.

## Evidence and limitations

Extracted the archive into a fresh directory. Reviewed the application HTML/CSS/inline JS, four standalone JS files, three SQL migrations, asset manifest and five documentation files (1,838 physical lines of source/docs; 172,299 bytes of HTML/JS/SQL). Many physical lines contain several hundred characters of code. All five JavaScript units passed `node --check`; 49 raster assets passed Pillow integrity checks; 38 numbered community JPEGs are present; all literal numbered community references resolve. All 19 distinct literal full asset-path references checked exist; main stylesheet passed top-level tinycss2 parsing (not a cascade or declaration correctness proof). Archive has 68 files. No live DB queries or writes were made. Chromium launched but navigating to localhost returned `ERR_BLOCKED_BY_ADMINISTRATOR`; managed policy blocks URL navigation. This is not evidence of a defect in the app. Three actual source functions were executed in isolated Node VM contexts with controlled stubs, not a browser and not actual Supabase. SQL was inspected, not executed; RLS conclusions below are static findings or hypotheses to validate. Not a certification of every browser path, database policy, or visual layout.

## Reproduced isolated-function tests

| Test | Simulated input | Observed | Expected |
|---|---|---|---|
| T01 | `onSession` with `TOKEN_REFRESHED` and an authenticated user | calls originalGo('Home') | keep current route |
| T02 | `savePosition` with valid coordinates and RPC data=false, error=null | says location updated; then fetches results | explain throttle, use last valid location |
| T03 | `search('Nagano')` with only `discoverSearch` present | navigates to Discover; search value remains empty | populate and apply query |

## Defect register

Severity: P0 = security/privacy or significant state corruption; P1 = core functionality; P2 = secondary usability/reliability; P3 = maintenance. Status: S = confirmed by source, T = isolated test, R = runtime-dependent risk requiring verification, D = deliberately incomplete feature. Line references use original physical lines, not formatted code.

### Navigation and session lifecycle

| ID | Priority/status | Source | Finding and recommended action |
|---|---|---|---|
| N01 | P1/T | stage2.js:59–65 | Every authenticated session event triggers Home, including token refresh. Only route on explicit sign-in if necessary; preserve requested route on refresh. |
| N02 | P1/S | stage2.js:185–186 | Auth listener and getSession initiate separate session handling. Consolidate initialization, deduplicate events and prevent stale async profile reads. |
| N03 | P1/S | index.html:443–448; live-community.js:27 | History and bfcache call original lexical go, bypass wrappers; old Communities screen can reappear. Centralize history, canonical route, guard and disposal. |
| N04 | P1/S | index.html:398–400,443; live-community.js:27 | Live-Community menu name differs from Communities state; active highlight fails. Canonical route plus legacy alias. |
| N05 | P1/T | index.html:417,472 | Global search targets peopleSearch rather than discoverSearch. Set query in state before rendering. |
| N06 | P1/S | index.html:442,486; live-community.js:19,27; stage3.js:148 | Asynchronous Stories refresh calls original render, overwriting Live-Community or profile editor. Update only relevant story surface; guard by route/session. |
| N07 | P1/S | index.html:389 (page initialization),421–445 | Invalid cached page is not reset if restoreRoute rejects candidate; listing can dereference undefined catalog. Validate before initial render. |
| N08 | P2/S | index.html:423–424; stage2.js:172–179 | Viewing profiles and opening account editor bypass ordinary history tracking. Back/Forward cannot consistently restore profile identity/editor. Use route plus subroute and member UUID. |
| N09 | P0/S | live-community.js:26–29; stage2.js:59–65,181 | Session loss and internal navigation do not always dispose room media/channel; room may remain active behind auth overlay. Cleanup on every exit, logout, page teardown, session change. |
| N10 | P1/R | stage2.js:28–45,59–65,185–186 | Login/auth completion and unconditional renderAuth can race; auth overlay may reappear or be hidden while editing. Use explicit state machine and await one transition. |
| N11 | P1/R | stage2.js:46–65 | In-flight profile/settings reads can complete after logout or account switch; stale data may appear and UI may reopen. Use session generation/user checks. |
| N12 | P1/S | stage2.js:94–136; index.html:486 | Successful uploads/save can unconditionally render editor even after navigation. Keep route-aware updates; preserve unsaved edits. |
| N13 | P2/S | index.html:447–448 | Scroll/page restoration not coordinated with async render. Store per-route scroll and restore after route commit. |
| N14 | P1/R | stage2.js:8,33,38,41 | Recovery detection and redirect URL depend on auth flow; file origin is unsuitable for hosted callbacks. Test approved localhost and HTTPS URLs, explicit PASSWORD_RECOVERY, expired links and PKCE if used. |

### Nearby Discovery

| ID | Priority/status | Source | Finding and recommended action |
|---|---|---|---|
| L01 | P1/S | index.html:30,96,354–356 | Entire sidebar (sole Nearby UI) hidden at widths <=1120px. Place canonical accessible Nearby panel in Discover and retain desktop summary. |
| L02 | P1/T | stage3.js:72–81; v0.10 SQL:65–72 | RPC false (15-minute throttle) treated as success. Distinguish throttled vs stored vs error. |
| L03 | P1/S | stage3.js:21–30,33–45 | Empty result has no retry/refresh action and no distinction between no origin, no eligible users, stale origin. Offer refresh location/results and status. |
| L04 | P1/R | stage3.js:47–69,75 | Secure context and permissions checked; high accuracy, 25s timeout, >10km rejection may fail Windows desktop location. Test localhost, browser and OS permissions; give retry options. |
| L05 | P1/S | stage3.js:101–111; stage2.js:55–57,135–137 | Separate settings copies; enabling Nearby does not update App2 settings directly. One authoritative settings store, event synchronization. |
| L06 | P1/S | stage3.js:114–137 | Opt-in before successful location save can leave enabled but without location. Make partial failure explicit and provide retry/disable. |
| L07 | P1/R | stage3.js:84–99,114–157 | Async location operations can overlap logout, disable or account switch. Invalidate pending work; backend serialize disable/update. |
| L08 | P2/S | stage3.js:139–165 | Every non-refresh session resets location-attempt flag; DOMContentLoaded can separately start init. Deduplicate per user/session. |
| L09 | P2/S | stage3.js:33–45,159 | Refresh only retrieves rows, not fresh coordinates. Add separate refresh position and fetch results actions. |
| L10 | P1/S | v0.10 SQL:96–126 | Empty array is valid when caller lacks fresh origin, peer opted out/private, self excluded, peer older than 24h, >50km, or missing profiles. Test all these as distinct cases. |
| L11 | P0/R | v0.10 SQL:25–76; schema.sql:65–75 | Direct settings writes can bypass location-deleting RPC; enable/disable and location writes can race. Restrict location preference mutation to RPC and serialize per user. Test stale records and concurrent actions. |
| L12 | P0/R | v0.10 SQL:47–130 | Coarse distance and write throttle are useful but client coordinates are untrusted, throttling isn't atomic, and read RPC has no independent request rate limit. Review abuse resistance before launch. |

### Media, Stories and profile

| ID | Priority/status | Source | Finding and recommended action |
|---|---|---|---|
| M01 | P1/S | index.html:486 | Signed-URL failures converted to empty strings and rendered as images. Skip inaccessible media or render explicit fallback with retry. Log sanitized error. |
| M02 | P1/S | index.html:401–406,411,486 | Demo stories include a fake own story and remain on backend failure; separate demo and signed-in states. |
| M03 | P1/S | index.html:428–438 | Own profile falls back to hardcoded name, stock photo, demo posts/stats/highlights and interests; show actual account data or empty states. |
| M04 | P1/S | index.html:412,457 | Composer and post author hardcoded; use authenticated ID/profile. |
| M05 | P1/S | stage2.js:111,133,157–160 | Upload button lookup uses .upload-line absent from current markup. Bind actual button and prevent duplicate upload. |
| M06 | P1/S | stage2.js:114–128; index.html:462 | Upload and database update/insert are separate; failure can orphan uploaded media. Add compensating cleanup and stale-operation guards. |
| M07 | P2/S | stage2.js:68–89,147–160; index.html:434–438 | Header avatars have fallback, profile/editor/feed/story images lack uniform error fallback. Build one image component with appropriate placeholder; use same identity across views. |
| M08 | P1/S | index.html:411,463–464,486 | Stories grouped by display name, not user UUID; duplicate names merge stories; apostrophes can break inline handlers. Use UUID and event listeners. |
| M09 | P1/S | index.html:462,486 | Newly posted signed URL lasts 86400s; refresh uses remaining expiry. Signed URLs already issued should not be assumed to revoke instantly on deletion/expiry; use short TTL, refresh on demand and test. |
| M10 | P2/S | index.html:455–462 | Object URLs created without revocation; selected media shared across story/post composer. Own preview resources by modal/post and release appropriately. |
| M11 | P2/S | index.html:485 | New IntersectionObserver created every render, no explicit disconnect of prior observer. Manage observer lifecycle and stop detached video. |
| M12 | P2/S | index.html:460–462; v0.10 SQL:179–181 | Storage accepts video, story UI is photo-only. Video support is incomplete, not a missing-file issue. |
| M13 | P1/R | index.html:486 | Story query depends on foreign key and live schema; a missing migration can retain demo stories. Check real error in logs; do not rerun blindly. |
| M14 | P2/S | index.html:486 | Oldest-first 100-row limit can hide new stories on busy site. Page and order intentionally. |
| M15 | P2/S | index.html:462; v0.10 SQL:137 | Caption length max 240 enforced server-side, not in client textarea. Validate length and MIME consistently. |
| M16 | P2/S | v0.10 SQL:191–193; schema.sql:109–147 | Old avatar uploads and expired story files have no scheduled cleanup in supplied code. Plan retention/storage deletion without breaking active references. |

### Security, privacy and data ownership

| ID | Priority/status | Source | Finding and recommended action |
|---|---|---|---|
| S01 | P0/S | index.html:395,411,438,457,464,476; live-community.js:21 | Unescaped values in HTML/inline handler contexts (post text, stored profile values, messages, story names/captions, reaction toast). Use textContent/DOM APIs, validated URLs, no generated inline handlers for untrusted data. |
| S02 | P0/S | stage3.js:13–17,92–95 | Nearby panel inserts dynamic error text into innerHTML. Render errors as text, keep static buttons separate. |
| S03 | P0/S | schema.sql:41–43,109–121; v0.10 SQL:167–183 | Private-account preference not enforced for profiles or stories; profile media public. Define privacy scope; enforce server-side. Nearby RPC does exclude private peers. |
| S04 | P0/S | index.html:389,449–459,476; stage2.js:181 | Demo arrays/likes/follows/messages/posts not reset on account change. Data from one local session can appear for another account within same tab. Reset per user and avoid treating demo as real. |
| S05 | P0/R | v0.12 SQL:83–89,150–158 | anon directory policy invokes helper granted only authenticated; permission behavior needs actual role test. Split anon/public policy and authenticated member policy. |
| S06 | P0/R | v0.12 SQL:233–254 | Moderators can target other non-owner memberships, including higher roles; can remove banned memberships; users can delete own banned membership. Define hierarchy and persistent ban rules before exposing operations. |
| S07 | P1/S | v0.12 SQL:214–231 | Public join status approved but approved_at forced null. Set trusted timestamps in trigger/RPC, do not trust client. |
| S08 | P1/R | v0.10 SQL:182–183 | Migration creates active-story storage policy without first dropping same policy name; second run may error. Make migration idempotent and test from clean and upgraded DB. |
| S09 | P1/R | schema.sql:79–98 | Untrusted signup metadata may violate profile constraints and cause auth trigger failure. Normalize/limit server-side, test missing metadata. |
| S10 | P1/S | index.html:335; supabase-config.js | CDN Supabase dependency uses floating major @2 and no local fallback. Pin verified version; handle network/CDN failure explicitly. Public publishable key is appropriate; do not embed service-role keys. |
| S11 | P1/R | stage2.js:5,10,17,183–187 | createClient failure can leave configured true but client null; downstream auth method calls can throw. Separate configured from initialized/healthy. |

### Live-Community

| ID | Priority/status | Source | Finding and recommended action |
|---|---|---|---|
| C01 | P1/D | live-community.js:5–9,15–16; v0.12 SQL | All six communities, member counts and cards are hardcoded. No actual communities or community_members queries in JS. Integrate UUID-based directory and membership. |
| C02 | P0/S | live-community.js:20–24 | Public broadcast channel, no membership authorization, payload sender identity trusted. Use private authorized channels and server-enforced roles; do not assume authenticated client implies trusted payload. |
| C03 | P1/S | live-community.js:10,21 | Presence defaults to one, never displays zero and is not reset on exit. Track current channel with explicit connecting/error/zero states. |
| C04 | P1/S | live-community.js:25–26 | Repeated camera activation can create multiple streams; only latest stopped. Await one acquisition, dispose previous and handle late resolution after exit. |
| C05 | P1/S | live-community.js:10,17,24–25 | Button labels/state disagree at entry and after toggles; reset to disabled when no track. |
| C06 | P1/R | live-community.js:19–26 | Channel callbacks reference global room/channel; late callbacks after exit/room switch may touch stale/null state. Capture channel per lifecycle and ignore old events. |
| C07 | P1/S | live-community.js:21,24 | No visible subscription or send failure state; locally appended messages can look delivered when send failed. Track status and acknowledgements. |
| C08 | P1/D | live-community.js:20–24 | Chat memory only; no moderation, durable history or rate limits. Backend design needed; do not promise message recovery. |
| C09 | P1/D | live-community.js:17,25 | Camera/mic local preview only, no remote stream. Document limitation in UI and integrate server-issued media tokens later. |
| C10 | P2/S | live-community.js:16,19 | Search promises interests/locations but only names/descriptions searched; pills static spans. Implement functional category filter or label as decoration. |
| C11 | P1/R | live-community.js:27–29 | Can mount despite auth guard or restored guest state, and direct enter exposed. Ensure authenticated route guard plus server auth. |

### Prototype and UX scope

| ID | Priority/status | Source | Finding and recommended action |
|---|---|---|---|
| U01 | P1/D | index.html:365–389,449–459 | Posts, likes, comments, saves and follows are in-memory demos; no persisted records. Preserve UI, label demos, implement backend separately. |
| U02 | P1/D | index.html:414–420,473–481 | Discover, Messages, Jobs, Market, Business, Dating, Events, Food use sample content. Draft save just closes modal/toasts. Not functioning live services yet. |
| U03 | P2/S | index.html:458–459,411 | Seeded counts not backed by actual comment text; after first comment count can drop to 1. Do not show fabricated counts for live data. |
| U04 | P2/S | index.html:482–483 | Share link builds #post-id but router doesn't resolve it; file:// URLs unsuitable for sharing. Add hosted deep link for persisted post UUID only. |
| U05 | P2/S | index.html:455,460 | Tag people, feeling/activity and story controls not fully implemented. Explicitly mark nonfunctional actions. |
| U06 | P2/S | index.html:398–400,442 | Mobile navigation exposes limited sections, no full menu, no active state. Provide accessible More and canonical nav state. |
| U07 | P2/S | index.html:1–330 | Large layered stylesheet (~49KB); overlapping breakpoints, repeated declarations. Extract styles into components without changing branding; test at 390/760/1000/1120/1440 widths. |
| U08 | P2/R | index.html:396–397,455–464 | Modal has no explicit focus management, dialog semantics or Escape handling; verify keyboard and screen reader paths. |
| U09 | P2/S | stage2.js:29,43–44 | Busy auth re-render clears inputs and only some forms disable submit. Preserve safe input state and lock repeated requests. |
| U10 | P3/S | README.md, CHANGELOG.md, STAGE-2-CHECKLIST.md, root folder | Version naming and setup instructions drift. Keep one release manifest, migration sequence and local launch guide. |

## Release gates (do not mark passed before running)

1. **Navigation:** login, token refresh, tab focus, session expiry, browser Back/Forward, refresh, invalid route, profile edit, late Stories response, room exit; no unexpected page changes or camera/mic leak.
2. **Images:** extract ZIP, serve HTTP localhost, inspect Network for 404/401/403, verify static assets, real avatar/cover, expired signed story, failed URL and slow network; deterministic fallback. Test account display names with apostrophes and duplicate names.
3. **Nearby:** browser location allowed/denied/timeout, valid position, throttle, missing RPC, empty results, opt-out deletion, private account, stale location, 50km boundary and two opt-in accounts. Test mobile and desktop. Use synthetic staging coordinates rather than collecting real location unnecessarily.
4. **Security:** RLS positive and negative tests with two disposable accounts, anonymous community access, roles/bans, private data, public media, payload validation, account-switch and session races. Do not expose a secret key.
5. **All sections:** test every menu, dialog, keyboard path, image failure, loading/empty/error state, mobile layout. Explicitly distinguish demo vs live functionality.
6. **Deployment:** local extracted folder via localhost, separate staging frontend and Supabase project, migrations in order `schema.sql`, `v0.10-location-stories.sql`, `v0.12-communities-foundation.sql`, then reviewed additive repair migration. Verify staging URL allowlist. Keep original ZIP and database backup.

## Proposed implementation sequence

- Fresh v0.13-based repair branch: single router and session controller; route-scoped rendering and cleanup; automated regression tests. Do not use v0.14 as source for this work.
- Media component and real account identity; separate sample data; handle signed URLs and upload errors.
- Nearby discovery accessible in Discover on every viewport; clear permission, backend and result states; backend opt-out and rate-limit hardening.
- Fix security and privacy issues, RLS rules, channel authorization and lifecycle; run staging tests before production.
- Connect remaining prototype features in separate incremental releases. Do not present local preview as remote video or demo messaging as real delivery.

**Conclusion:** three isolated defects reproduced; other issues are documented source observations or runtime-dependent risks. No complete end-to-end validation has been achieved. Preserve v0.13 unchanged until repairs and regression tests are ready.
