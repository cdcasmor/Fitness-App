# Supabase Email OTP Setup (6-Digit Code)

MONOLITH signs users in via Supabase Email OTP (`POST /auth/v1/otp` + `POST /auth/v1/verify` with `type: "email"`) and a native 6-digit code entry screen (`EmailOtpCodeView`). We do **not** use magic-link redirects for email sign-in.

## Required Supabase Dashboard Template Change

By default, Supabase's **Magic Link** email template only renders a clickable confirmation link (`{{ .ConfirmationURL }}`) and hides the 6-digit token. Update it once per project (staging and production):

1. Open **Supabase Dashboard → Authentication → Email Templates → Magic Link**.
2. Set the subject to: `Your MONOLITH login code`
3. Update the template body so it includes `{{ .Token }}`:

```html
<h2>Your MONOLITH login code</h2>
<p>Enter this 6-digit code in the MONOLITH app to sign in:</p>
<p style="font-size: 28px; font-weight: bold; letter-spacing: 6px;">{{ .Token }}</p>
<p>This code expires shortly. If you did not request it, you can ignore this email.</p>
```

4. Click **Save**.

## Recommended Auth Settings

- **Authentication → Providers → Email**: keep **Enable Email provider** ON; **Confirm email** ON.
- **Email OTP Expiration**: 600–900 seconds (10–15 minutes).
- **Rate Limits**: the iOS client enforces a 60-second resend cooldown (`OtpResendCooldown`) and surfaces HTTP `429` as a clear wait message.
