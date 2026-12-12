# MONOLITH — Compliance, Privacy, Security & Safety v6.1

Not legal advice; have a UK/US privacy lawyer review before public launch (Q-13). Cesar is UK-based now and planning to move to the US, so plan for both UK GDPR and US state privacy/health-data laws.

## 1. Apple / App Store

- HealthKit: data used only for fitness features; never for ads, never sold, never sent to third-party analytics. Usage strings (from V5, kept): read — HRV and sleep to calculate readiness (NSOD); write — completed 3-Block workouts and energy burned.
- Must support **account deletion in-app** and Sign in with Apple when offering other third-party sign-in.
- Privacy nutrition labels: Health & Fitness, Photos, Identifiers, Usage Data (accurate, updated each release).
- Subscriptions via StoreKit 2; restore purchases; clear pricing; no dark patterns (cancel paths visible).
- Medical claims: BF%, readiness and nutrition are **estimates for fitness purposes**, not diagnoses. Avoid "clinical", "diagnose", "treat" in UI copy (several older docs use "clinical"; keep that internal).

## 2. UK GDPR / US privacy

| Requirement             | Implementation                                                                                             |
| ----------------------- | ---------------------------------------------------------------------------------------------------------- |
| Lawful basis            | Explicit consent for health data (special category); separate toggles for HealthKit, photos, AI processing |
| Age                     | DOB at onboarding; block under 18 everywhere (D-24)                                                        |
| Transparency            | Privacy policy + ToS on Cloudflare Pages; in-app links                                                     |
| Data minimisation       | Store only HealthKit types NSOD uses                                                                       |
| Processors              | Supabase, Cloudflare, Google (Gemini API, paid tier: confirm no-training terms) → DPAs; list in policy     |
| International transfers | Supabase in Canada (ca-central-1), Cloudflare global; UK→CA has UK adequacy, CA→US uses DPAs               |
| Rights                  | Export (`/v1/export`), delete (30-day hard delete), rectify (edit screens)                                 |
| Breach                  | Runbook: detect → contain → notify ICO within 72 h when required                                           |

## 3. Security

- RLS on every table; CI cross-user test (Gate 3).
- Client has only the Supabase anon key; all AI and NSOD calls go through the Worker with the user's JWT + App Attest.
- Secrets: Keychain locally; Cloudflare/Supabase/GitHub secret stores in CI; gitleaks on every PR.
- Photos: private bucket, signed URLs ≤ 5 min, EXIF/location stripped on upload.
- Rate limits per user on AI endpoints (AI Gateway + Worker), daily AI budget per user.
- Dependency audit + Dependabot; minimal entitlements; reviewed `Info.plist` diff on every PR.

## 4. Safety guardrails (product)

- **Prep Mode (F-30/31) needs a safety review before any build.** "Aldosterone flush", peak-week water and sodium manipulation, and aggressive deficits can cause real harm. Minimum: hard floors on calories/fluids, no water-cutting automation, prominent "work with a qualified coach/clinician" gating, age 18+ only.
- Body-comp copy: neutral, never shaming; check-in lock (F-15) defaults off and can always be cleared by submitting.
- Refine pain/injury intents only reduce or swap, and suggest professional advice.
- Nutrition: no targets below a safe floor (e.g. BMR) without a warning; no "fat-burning" promises.
- Accessibility: VoiceOver, Dynamic Type, contrast ≥7:1.

## 5. Legal checklist (from Oct-2026 decision, kept)

Privacy policy · Terms of service · consent records · data deletion · SDK audit · accessibility statement · no dark patterns · subscription terms · health disclaimer · DPA list · cookie notice for the website.
