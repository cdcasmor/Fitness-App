> **Superseded:** sections A–C below are done (history). Current queue for Antigravity (18 Dec): see "D. Next for Antigravity".

# Antigravity queue — core functionality first (13 Dec 2026, 18:10)

The owner's priority: **core app functionality first, AI features next, nice-to-haves (widgets, glass polish, logo) last.**
Work top to bottom. One task = one branch `feat/<id>` = one PR against `main`. Before each task: `git checkout main && git pull`.
Follow CLAUDE.md, CONVENTIONS.md, docs/06_AI_SPEC.md, docs/05_NSOD_ENGINE_SPEC.md, docs/04_DATA_MODEL.md. Files ≤ 200 lines, tests first, design tokens only.
Claude reviews (Gate 2) and squash-merges when CI is green. Open the PR as soon as a task is done, then start the next one — don't wait for review.

Hard rules: NSOD owns every load/set/rep/RPE number; Gemini output never sets numbers. Every Gemini response is validated with Zod (`packages/schemas`) on the Worker and decoded strictly on iOS. The Gemini key lives only in the Worker secret `GEMINI_API_KEY` (never in the app, code, logs, tests or PR text). Test data is fake (`test-user-1`, `athlete@example.com`).

## A. Core loop (do these first)

- **C1 Program persistence + week progression** (`feat/C1-program-progression`): the active 6-week program is a SwiftData model (weeks → days → exercises → planned sets). Finishing a workout saves every logged set (load, reps, RPE) and calls `NsodClient` (`POST /v1/nsod/next`) to compute next week's targets for each exercise; store them on the next occurrence. Offline: queue the request and retry on next launch; never block the user. Week 6 is deload. AC: unit tests for the save + apply path with a stubbed client; finishing day 1 week 1 visibly changes week 2 targets.
- **C2 Session history + exercise history** (`feat/C2-history`): History list of past sessions (date, duration, volume, top sets) and a per-exercise history/PR chart in Workout Details. Data comes from C1's saved sets.
- **C3 Resume + edge cases** (`feat/C3-session-resume`): an in-progress session survives app kill and relaunch; skip exercise; add an extra set; edit a completed set; discard workout with confirmation.
- **C4 Accounts + sync — PRIORITY, do right after C1** (`feat/C4-auth-sync`): Supabase Auth with three sign-in options on a Welcome screen before onboarding: **email one-time code** (works today), **Continue with Google** (Supabase OAuth via ASWebAuthenticationSession, redirect `monolith://auth-callback`), and **Sign in with Apple** behind a feature flag (off until the paid Apple developer account is active; App Store rule 4.8 requires it once Google is offered, so it ships before TestFlight). New migration: `handle_new_user` trigger on `auth.users` that inserts the `public.profiles` row; onboarding answers save to that profile. Add **Delete account** in Settings (App Store requirement): Worker endpoint using the service role deletes the auth user, cascades user rows and storage objects. Sign-out clears local data after confirmation. Sync profile, programs, sessions and sets to the existing tables with RLS; local-first, last-write-wins on `updated_at`. Supabase URL + anon key in a gitignored xcconfig; commit only `Secrets.example.xcconfig`. pgTAP tests for the trigger and any new policies (`pnpm test:rls`). AC: a brand-new user can install, create an account with email code or Google, complete onboarding, get a program, sign out, sign back in and see the same data.
- **C5 Borders on Nutrition + Profile** (`feat/C5-borderless-nutrition-profile`): remove the grey tile borders on the Nutrition and Profile tabs so they match the borderless Command Center (#32). Tokens only. Small task — do it right after C4.

## B. AI features (Worker endpoints + iOS screens), in this order

Each endpoint: Hono route in `services/api`, request/response Zod schemas in `packages/schemas`, Gemini call via REST with `GEMINI_API_KEY` from `env`, model per docs/06_AI_SPEC.md, structured JSON output, schema-validate, one retry on invalid JSON, then a typed error. Tests stub `fetch` — no real Gemini calls in CI. Rate-limit per user, log only request ids and latency.

- **AI1 Program generation (A1/F-04)** (`feat/AI1-program-generation`): `POST /v1/ai/program` takes goal, experience, days/week, equipment, session length; Gemini proposes exercise selection/order per day from the exercise catalog ids only (reject unknown ids); the Worker then fills every number with NSOD starting rules; returns `ProgramSchema`. Seeded so identical inputs give the same structure. Beginners never get undulating periodization. iOS: onboarding's last step generates the program, with a loading state and a fallback to the local template if offline.
- **AI2 Refine (A2/F-11)** (`feat/AI2-refine`): `POST /v1/ai/refine` — Gemini classifies free text into a typed `RefineIntent`; NSOD applies deterministic deltas; pain/soreness text always maps to swap/hold, never progress. iOS: "Refine" button on the program screen with a text box and a diff preview the user confirms.
- **AI3 Food logging (A3/F-13)** (`feat/AI3-food-ai`): `POST /v1/ai/food` accepts text or a photo (upload to private Supabase storage, pass a signed URL); returns `{items[], kcal, protein, carbs, fat, confidence}`. iOS: camera/photo/text entry on the Nutrition add sheet; the user edits and confirms; never auto-logs.
- **AI4 Scans: InBody photo + body-fat photos (A4/F-14)** (`feat/AI4-scans`): real camera flows, not placeholders. (a) **InBody/DEXA scan**: camera (or photo library) captures the printout → private Supabase storage → signed URL → Gemini extracts weight, BF%, skeletal muscle mass, etc. into a Zod-validated schema → user reviews/edits → saved as a scan anchor. (b) **Body-fat photos**: guided front/side/back capture with an outline overlay → private storage → BF% estimate → smoothing per F-14 (±1.5% cap, scan anchors, 14-day averaging) in a pure tested function. Add `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription`. Photos never leave private storage; no photos in tests or PRs.

## C. After A and B

- F5 ≡ menu polish (Profile, Settings, Units, Privacy, Help, Log out with confirmation).
- M1 images 2: remaining exercise thumbnails per docs/15_IMAGE_PROMPTS.md.
- LG1 Liquid Glass pass; F6 lock-screen Live Activity glass; BR1 logo + app icon drafts.

Not now: M5 readiness/HealthKit logic (`risk:logic`, needs a spec card).

## D. Next for Antigravity (18 Dec 2026)

Claude builds the logic, server and tests for each; Antigravity builds the screens. One task per branch and PR; design tokens only.

- **AG-1 Paywall screens** (launch plan W2.3): plan picker, trial, restore purchases, terms + privacy links; reads the tier from `/v1/me/entitlements`. Testers and grants never see it.
- **AG-2 Allowance screen** (W1.7): what's left this week/month on free and Premium, using the messages already in `AiErrorText`.
- **AG-3 Exercise browser** (D-61 phase 4): filters by movement type, equipment and muscle, using `ExerciseCatalog.info`.
- **AG-4 Split picker** (D-61 phase 4): choose a split in onboarding and Change my program, once `splits.json` lands.
- **AG-5 Exercise photos** (W8.2): thumbnails for the 62 new exercises (Gemini Mac app, prompts in `15_IMAGE_PROMPTS.md` style).
