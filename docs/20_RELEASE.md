# MONOLITH — Release guide: testers and App Store (17 Dec 2026)

## 1. A tester on another iPhone (another tester's)

**Today (free Personal Team) — works now, with limits**

- Plug her iPhone into the Mac (or same Wi‑Fi after first pairing), enable Developer Mode on her phone (Settings → Privacy & Security → Developer Mode), select her phone in Xcode, press Run.
- Limits of the free team: the app stops opening after **7 days** (re-install from Xcode), max **3 devices**, some capabilities limited.

**What testers need today (18 Dec)**

- Sign-in codes: staging uses Supabase's built-in email sender, which only delivers to members of the Supabase organisation. Invite each tester (Organization → Team → Invite, role Developer) and have them accept. The proper fix is a real email service (e.g. Resend) on a domain we own.
- After install: Settings → General → VPN & Device Management → trust the developer app. If "Verify App" does nothing, switch network (Wi-Fi ↔ mobile data), turn off VPN/Private Relay, check Date & Time is automatic, then retry.
- Installing over Wi-Fi can fail ("Failed to install the app on the device"): plug the phone in with a cable, unlock it, keep the screen on, run again.
- Testers get full access free: staging gives everyone the tester tier; in production use `pnpm --filter api grant tester <email>`.

**Recommended — TestFlight (needs the paid Apple Developer Program, $99/yr)**

1. Finish the Developer Program enrolment (Apple support call pending).
2. In App Store Connect: create the app record (bundle id `com.cdcasmor.monolith`), add the watch app + widget extension to the same record (they ship inside the app).
3. Set `DEVELOPMENT_TEAM` to the paid team in Xcode (replaces the free team id) and enable Sign in with Apple, HealthKit, App Groups, Push for the paid team.
4. Xcode → Product → Archive → Distribute → App Store Connect → Upload.
5. App Store Connect → TestFlight:
   - **Internal testing** (fastest, no review): add the tester as a user on your team (App Store Connect → Users and Access, role "Customer Support" or "Developer"), then add her to the internal group. She installs the **TestFlight** app and accepts the invite. Builds last 90 days.
   - **External testing** (anyone by email or public link, up to 10,000): first build needs a short Beta App Review (~1 day). Needs a test account note and contact info.
6. Each new merge → archive + upload → testers get the update automatically.

## 2. App Store release checklist

**Account & build**

- Paid Developer Program; production bundle ids; production Supabase + Worker (today everything points at **staging**); separate production Gemini key with a spend cap.
- Switch the GitHub repo back to private before launch (D-40).
- Export compliance: HTTPS only → set `ITSAppUsesNonExemptEncryption = NO`.

**Apple review requirements that affect the app**

- **Sign in with Apple must be offered** because the app offers Google sign-in (App Review Guideline 4.8, login services). Built behind a flag; turn on with the paid team.
- **Account deletion in-app** — done (Profile → Delete account).
- **HealthKit**: usage strings done; don't store Health data in iCloud; explain readiness use in review notes; no medical claims (keep "fitness estimate" wording).
- **Subscriptions** (MONOLITH Pro / second plan): must use StoreKit in-app purchase, with a paywall, restore purchases, and links to terms + privacy policy.
- **AI features**: review notes describing what is sent to the model; content reporting not needed (no user-to-user content).

**App Store Connect listing**

- Privacy policy URL (public web page) and final Terms (lawyer-reviewed, replaces the placeholder in-app).
- App Privacy "nutrition label": data collected (email, name, fitness/health-derived data, photos you upload, usage), linked to user, not used for tracking.
- Screenshots: 6.9" and 6.5" iPhone (and Apple Watch); app icon 1024 px; description, keywords, support URL; age rating questionnaire; category Health & Fitness.
- Review notes + a demo account (fake data) so the reviewer can sign in.

**Before submitting**

- Full test plan (`19_TEST_PLAN.md`) on device + TestFlight round with a few testers.
- Real per-activity photography (licensed or generated) — no stock photos without a licence.
- Crash reporting / analytics decision.
