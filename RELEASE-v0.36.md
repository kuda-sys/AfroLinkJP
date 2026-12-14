# AfroLinkJP v0.36 — Integration & Reliability
Baseline: original AfroLink v0.35 Dating archive; prior archive unchanged. This is a release candidate for private staging, not a certified production release.

## Implemented
- Home: isolates ranking and story rendering failures; falls back to retrieved chronological posts if ranking fails. Profile fetches cannot publish results from stale route generations. Home signed media URL preparation uses at most six concurrent workers, with an eight-second overall preparation budget and per-request deadline. Text remains visible; unavailable media can be retried by refreshing. Deadlines bound UI waits, not necessarily transport-level cancellation. Primary query failure still shows error and retry rather than showing stale or possibly unauthorized posts.
- Live: video signed URL is the required result; failure of likes, saved state, comments, creator metadata or follow status does not discard otherwise playable video. Unknown like/save states disable their mutation controls; unknown counts are shown as a dash; unknown follow status hides follow action. Video query deadline, independent ranking fallback, URL validation and detached-card gesture/retry guards. Dedicated navigation retained.
- Messenger: bounded inbox query waits, non-overlapping background polling and request serial checks so superseded responses cannot replace the latest inbox.
- UI: lazy asynchronous avatar decode, keyboard focus outlines, disabled control state, wrapping long content, reduced-motion CSS for rebuilt surfaces.
- No new schema, data migration, deployment or APK. All 20 files in supabase/ unchanged byte-for-byte.

## Verification
80/80 checks passed across six suites (10 new integration, 14 Dating, 14 Home/recommendation, 16 Marketplace/Messenger, 5 actual video fixture playback and 21 ranking unit checks). 18/18 syntax checks (17 external JavaScript files plus one inline script) passed. Browser tests use Chromium and a simulated Supabase service. Prior QA files remain historical; the v0.36 aggregate records the current run. No network or physical phone performance measurement, no full security penetration test, no production policy verification.
## Test before publishing
1. Extract the entire ZIP into a new folder; retain v0.35 and deployed supabase-config.js. Start with START-AFROLINKJP.bat or python -m http.server 5500 from the extracted application directory; visit localhost:5500. Existing working schema required; no new SQL to run.
2. Sign in on a staging deployment with two test accounts. Verify real posts, author details, photos and video, comments, likes, follows, refresh and logout/account switching. If Home fails, record the visible error and sanitized Network response status; do not share authorization headers, tokens or private content.
3. On Galaxy S22 Ultra check swipe responsiveness, buffering, backgrounding, keyboard/dark mode, Back navigation, Dating and Marketplace. Verify no camera/microphone continues after leaving Live.
4. Exercise unauthorized direct API calls for private media, messaging, dating and admin permissions; verify RLS, blocking, moderation and signed URL expiry. Dating age assurance/report workflow and expanded live broadcast infrastructure remain release blockers. No claim of complete security.
5. Only push to production after staging and device checks succeed. Preserve the deployed configuration and database/media backups. Rollback is the untouched v0.35 archive; no schema rollback needed for this revision.
