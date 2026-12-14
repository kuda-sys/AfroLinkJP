# AfroLinkJP v0.30 — Core Reconstruction (v0.29-based build)
2026-12-14 | Private integration candidate, not a production deployment.

This is the actual supplied v0.29 application, not the earlier isolated fictional-data Review builds. Original ZIP untouched. The original Supabase configuration and SQL scripts are byte-identical to the supplied baseline. No live data or services changed.

## Implemented
- Shared original SVG icons for desktop sidebar, six mobile destinations and more menu. Mobile Home, Discover, Live, Market, Dating, Menu; Messages and other legacy routes remain accessible. Dating internals unchanged.
- Home: composer first, stories, Home/Following selector, refresh, icon-based post actions, compact card layout; existing Nearby section retained. Home is the existing newest-first feed; Following filters its loaded batch. No claim of algorithmic personalization.
- Live Communities: entering opens the video feed automatically. Separate dark navigation: LIVE / Following / For You and Home / Rooms / Create / Inbox / Profile; sound toggle. Rooms button returns to the existing community directory.
- Existing RLS-filtered video posts and signed media URLs; asynchronous groups of up to three metadata requests sets, deduplication, active playback with next media prepared and previous metadata retained; other video sources unloaded. Native scroll snap remains. Single tap pause, double tap like, seek bar, save, comments/share/create as overlay sheets, creator profile and report menu. Live For You remains chronological. Like uses optimistic update with rollback. No new live-stream capacity.
- Limited Marketplace grid and Messages styling changes; no new listing/photo schema or message features.

## Installation and rollback
1. Keep the v0.29 ZIP and current deployed config. Back up your production database/media separately.
2. Extract this ZIP to a new folder. Use the existing local launcher or serve the application directory on localhost. It is connected to the configured backend: for independent tests, replace only the copied frontend public Supabase config with your staging project configuration and use staging accounts. Do not expose service-role credentials. No new SQL for this build.
3. Test real accounts, device playback, sign-in, permissions, uploads and WebRTC before replacing your live site. Do not run migrations or push to GitHub merely because this file exists.
4. Roll back by restoring the original v0.29 frontend; no database schema changes to reverse.

## Validation
17 JavaScript files/inline scripts passed Node syntax checks. 22/22 Chromium smoke checks passed in the simulated Supabase fixture, including actual decoding of generated local MP4 footage, direct Live entry, navigation, bounded initial preload, like persistence in fixture, comments overlay, rooms access, and existing route rendering. Test script and results included. No live Supabase, real Android hardware, native APK rebuild, multi-user WebRTC, or measured swipe latency validation performed. Older test reports are historical and are not evidence for this version.

## Next gates
Profile/Stories/Notifications/Discover/Messenger/Marketplace full behavior redesign; dedicated media lifecycle and scroll-position restoration; real device gesture/performance tests; video recording and follow overlays; ranking, reporting and explicit interest controls; server-side access policies, full pagination and data checks. Current Live video feed and Home remain chronological. Dating reserved for a later approved design reference.
