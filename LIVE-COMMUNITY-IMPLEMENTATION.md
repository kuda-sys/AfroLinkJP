# AfroLinkJP v0.14 — Live-Community implementation status and streaming plan

## v0.14 stability corrections
- Camera preview now prevents duplicate streams and stops local media tracks when leaving, signing out, or navigating away.
- Mic/camera controls reflect whether local media is actually active.
- Presence starts at zero and is updated from Realtime presence rather than assuming one member is present.
- Incoming chat and reaction payloads are validated and escaped before rendering.
- Community category filters now work; hardcoded community totals are labelled as preview data.
- Realtime chat remains transient and the current channel is not yet protected by database-backed community membership authorization.

## UI implemented in this build
- Renamed the navigation destination to **Live-Community** (legacy `Communities` route remains supported).
- Rebuilt the discovery view with responsive, large community tiles, cover photos, distinct community profile images, sample-data labels, search, and prominent Enter controls.
- Entering a community opens an immersive room view with live-style stage, chat panel, reactions, presence count, mic/camera toggles, and leave controls.
- Shared text chat, reactions, and presence use Supabase Realtime channels when the authenticated Supabase client is available. Broadcast chat is transient, not a stored message history.
- Browser camera/microphone preview is local. This is deliberately labelled in the UI; it does not claim to broadcast camera media to other participants.

## TikTok LIVE product patterns adapted
TikTok LIVE combines a broadcaster stage with audience chat and interaction. Its documented features include viewer comments/likes, Q&A, moderation and keyword filtering, guest/co-host participation, and creator/community discovery. TikTok's Multi-Guest formats have used grid/panel layouts; LIVE Q&A surfaces questions for the host; moderators can help manage comments and user behavior. AfroLinkJP's next streaming stage should implement the community equivalent: host stream, viewers, realtime chat, reactions, pinned question/Q&A, moderator roles, guest seats, invite link, report/mute/block, and clear host controls.

## Production live video (required before public launch)
A browser-only static site cannot securely mint stream tokens or relay video. Use LiveKit (WebRTC SFU) for low-latency media routing. A scalable broadcast room should have one or more publisher/host tracks and many viewer subscribers; multi-person camera rooms should use a limited guest/panel stage, with viewers receive-only. Do not use a mesh of every participant's browser-to-browser video connections for larger rooms.

1. Create a LiveKit Cloud project or self-host LiveKit.
2. Store API secret only in a server/Edge Function environment variable; never in `index.html`, `stage2.js`, or any public client config.
3. Implement an authenticated server/Edge Function such as `livekit-token` that validates the signed-in user, membership and role, then returns a short-lived room token for a specific community room. Grant publish permission to hosts/approved guests and subscribe-only to viewers.
4. Add LiveKit's web client SDK, connect with the returned token, publish camera/mic tracks for hosts/guests, subscribe/render tracks for viewers, and disconnect on leave.
5. Add room-level roles and database-backed moderation: owner, moderator, speaker, viewer; mute/remove/ban; report; rate limits; blocked terms; and age/safety policies.
6. For persistent chat, create a `community_messages` table with community ID, sender ID, body, timestamp, RLS policies, and retention/moderation controls. Keep Supabase Broadcast for lightweight reactions/presence; don't treat it as durable history.
7. Test Safari/iOS, Android Chrome, low-bandwidth adaptive video, permission-denied states, reconnects, room capacity, and host disconnect recovery.

## Current boundary
This version is a front-end community room and realtime chat foundation. Multi-user camera broadcasting, guest video, stream recording, gifts/monetization, and persistent moderated chat require the server-side streaming and database stages above. No credentials are embedded in this release.
