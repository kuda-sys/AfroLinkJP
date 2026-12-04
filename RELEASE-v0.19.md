# AfroLinkJP v0.19 — Auth Mockup Implemented

## What changed
- Rebuilt the login screen to match the approved mockup direction:
  - large left hero image
  - glassmorphism sign-in card
  - stronger welcome copy
  - rounded modern layout
- Rebuilt the dedicated verification page with:
  - bright white form area
  - large image panel on the right
  - smoother "check your email" and "verified" states
- Rebuilt the dedicated password recovery page with:
  - request-reset state
  - check-email state
  - new-password state
  - success state
- Reworked signup and in-app auth screens to use the same visual language.

## Files updated
- auth-theme.css
- auth-theme.js
- stage2.js
- verify-email.js
- reset-password.js
- RELEASE-v0.19.md

## Notes
- No new SQL migration is required for this UI update.
- Keep these Supabase redirect URLs configured:
  - https://kuda-sys.github.io/AfroLinkJP/
  - https://kuda-sys.github.io/AfroLinkJP/index.html
  - https://kuda-sys.github.io/AfroLinkJP/verify-email.html
  - https://kuda-sys.github.io/AfroLinkJP/reset-password.html
