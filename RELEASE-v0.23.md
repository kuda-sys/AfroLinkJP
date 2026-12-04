# AfroLinkJP v0.23 — Live Communities Foundation (pilot)

## Scope
Built from the approved v0.22 checkpoint. Existing registration, email, media editing, dating, profiles, nearby discovery, administrator and message code remains in place. The earlier local-only camera preview is replaced by a shared WebRTC room controller. This is a small-group pilot, not a production-scale broadcast service.

### Member experience
- Create a named public or private community, with description, category and rules. The existing owner-membership trigger makes the creator the community owner. Public communities can be joined immediately; private community requests require approval through the existing Administration screen.
- Enter a community, then select Start live or Join live. Any approved member can start the first session and becomes the live host. There is one active live session per community; the maximum is four participants, including the host. A second tab for the same account cannot join the same session concurrently.
- Join with mic and camera off; switch either on independently. Each connected participant can listen or publish audio/video, subject to browser permissions. Use Enable sound if autoplay is blocked. The host ends the live session for everyone by leaving; a community moderator can ban a member through existing community administration. The member is removed on subsequent polling. There is no separate audience/guest-request feature in this pilot.
- Existing shared text chat is retained. Leaving the community, navigating away or logging out stops capture and closes peer connections. Unexpected loss of connection is handled by a lease and watchdog. Browser background throttling can disconnect a room.

## Installation (existing v0.22 only)
1. Keep the v0.22 ZIP and back up your live database and media separately.
2. Supabase Dashboard > AfroLinkJP > SQL Editor > New query. Open `supabase/LIVE-v0.23.sql` in Notepad, copy all, paste in the editor and click Run. Stop if there is an error. This additive, transactional migration introduces only three new tables and one RPC; no prior migration needs rerunning. It depends on the previously installed v0.12 community and v0.17 admin foundations. No database execution was performed in the development environment.
3. GitHub Desktop > AfroLinkJP > Repository > Show in Explorer. Extract the v0.23 ZIP, copy the **contents** of the application folder into your existing publishing folder, preserving your existing `supabase-config.js`. Commit and push. When GitHub Pages deploys, refresh the site using Ctrl+F5.
4. Do not change Brevo, email templates or the auth redirect URLs. No media-server secret is required for this pilot.

## Two-device test (required)
1. Sign in with two different verified AfroLinkJP accounts, on your PC and phone. Connect them to the same Wi-Fi initially. Use headphones to avoid feedback.
2. Account A: Live-Community > Create community > choose Public > Create > Enter community > Start live. Both devices are initially off.
3. Account B: Live-Community > Join community > Enter community > Join live. Allow audio playback if prompted.
4. On A, turn on mic only, grant microphone permission. Verify B hears A while A's camera remains off. Switch on the camera and verify B sees A. On B, enable mic and then camera, and verify A receives each stream.
5. Switch off each device independently, and verify the remote tile updates. Send a chat message. End the live session from the host and verify B returns to the inactive room. Test leaving via navigation and logout, and confirm the browser camera/microphone indicators turn off.
6. Repeat with phone on mobile data. Test private membership rejection/approval using a third account, room capacity, second-tab rejection and network loss. Do not launch publicly until these pass.

## Engineering and limitations
- Media is WebRTC peer-to-peer. Supabase handles only signaling, room presence and existing chat. The new RPC checks active confirmed account, approved membership and community visibility, enforces capacity atomically, validates signaling payloads, and restricts signals to the intended recipient. There are no direct client grants to the new tables.
- The default uses a public Google STUN endpoint, no TURN relay. Some mobile, corporate or restrictive networks may not connect. STUN is not a guaranteed relay. For reliable public broadcasting we should adopt a managed SFU/TURN service with short-lived, server-issued credentials. Never commit static TURN passwords or service-role keys to GitHub. Direct P2P calls can expose participants' network addresses to one another; not a privacy-anonymous broadcast. No recording by the application; participants may independently record.
- Four-person mesh is intentionally small; multiple live rooms and 1.5-second polling may consume Supabase quotas. No cost guarantee. Chat is stored using the existing table. Signaling data is deleted on acknowledgement/participant/session removal; disconnected peers expire after 35 seconds and are pruned on later room requests, not by a background scheduler. This pilot has not implemented scheduled global cleanup, SFU, audience mode, screen sharing, recording, gifts, or host speaker moderation.
- Host and guests must have network access and keep the app running. Use HTTPS and supported browsers. The local UI explicitly reports peer connection failure, rather than claiming remote video is working.

## Validation
- 22/22 simulated browser regression tests passed, including existing v0.22 features, community creation/public joining, local mic-only control and navigation/logout cleanup. The backend and local device permissions were fixtures in these tests.
- Real Chromium RTCPeerConnection offer/answer exchange passed using an in-memory RPC fixture. No usable ICE candidates were available in the restricted browser environment; remote media transmission, actual hardware permissions, database execution and live cross-network behavior remain unverified. See QA-RESULTS-v0.23-regression.json and QA-RESULTS-v0.23-live.json.
- Treat v0.23 as a pilot; v0.22 remains the stable rollback checkpoint. Replacing the frontend with v0.22 leaves the additive v0.23 database tables in place; do not delete them or restore the whole database casually.
