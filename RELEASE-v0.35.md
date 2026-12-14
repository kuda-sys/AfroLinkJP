# AfroLinkJP v0.35 — Dating Experience
Baseline: original v0.34 Recommendations archive. New original SVG icons and dating-only CSS. No Tinder code, assets or branding redistributed.
## Changes
- Photo-first discovery cards, two columns on mobile, optional single-card mode; explicit Like and Pass, no swipe required.
- Suggested (server compatibility flag) and Everyone (other eligible directory results) filters.
- Pass and undo are in-memory, account-scoped for this session. Like uses the existing afj_dating_interests table; only a fresh directory response with mutual=true triggers the match confirmation. Sent likes can be removed in Matches.
- Dedicated Discover, Matches, Messages, Profile navigation. Existing separate dating gallery, profile editor, adult opt-in, pause/delete, blocking and message flow retained. Existing non-match messaging remains possible from a profile (no new access-control policy).
- Existing compatibility algorithm uses reciprocal age/gender preferences, opted-in approximate distance where available, shared interests, confirmed active accounts and blocks. No proprietary Tinder ranking weights recovered or implemented.
## Reference inspection
Supplied XAPK manifest identifies com.tinder 17.47.0, base plus ARM64, English and mdpi splits. Base archive 4,942 entries, nine classes*.dex. Resource inventory includes main_cardstack_recs_view.xml, gamepad_button.xml, unified_static_image_rec_card_view.xml, unified_video_rec_card_view.xml, new_matches_list.xml, match_list_view.xml, activity_user_rec_profile.xml, swipe_tutorial_tap_to_like.lottie and gradient/gamepad tokens. These names support design cues, not proof of actual runtime behavior. No app execution, full DEX decompilation, signature verification, or backend inspection.
## Testing and deployment
14 dating checks and 14 v0.34 Home/Live regression checks passed in simulated Chromium. 17 JS syntax checks passed. All 20 files under supabase/ are byte-identical to v0.34. No new SQL required if prior schema installed. Extract to separate folder; test existing backend and device before pushing. Preserve deployed Supabase configuration and previous rollback archives.
## Known limits
Matches/sent likes are paginated from the existing eligible directory (60 per page); load more or refresh to see additional entries. Passes reset on reload/logout. Photos use existing short-lived signed URLs; refresh route to renew. No server-side change to authorization, age assurance, report workflow, or messaging rules. Adult self-attestation alone is not age verification. Dating-specific moderation/reporting and multi-account real backend testing are required before public launch. No live database changes, device tests or deployment performed.
