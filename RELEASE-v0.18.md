# AfroLinkJP v0.18 — Auth Flow & Welcome UI

This release introduces dedicated pages and a smoother onboarding experience.

## New in v0.18
- Dedicated `verify-email.html` page for email confirmation.
- Dedicated `reset-password.html` page for password recovery.
- Smooth post-action transitions: signup and forgot-password now move users straight to a “Check your email” instruction screen.
- Modernized welcome/sign-in/register UI with rotating hero banners and curved premium styling.
- Added welcoming image banner rotation using the supplied lifestyle visuals.
- Password reset emails now target `reset-password.html`.
- Signup confirmation emails now target `verify-email.html`.

## Important Supabase steps
In Supabase **Authentication → URL Configuration**, add these Redirect URLs:
- `https://YOUR-SITE/verify-email.html`
- `https://YOUR-SITE/reset-password.html`

Also keep your existing site URL and main homepage URL.

## How to test
1. Create a new account.
2. You should be moved to the dedicated **Check your email** verification page.
3. Click the email verification link or enter the code manually.
4. Try **Forgot password**. You should be moved to the dedicated **Check your email** reset page.
5. Click the reset link. You should land on the dedicated page that asks for a new password.
