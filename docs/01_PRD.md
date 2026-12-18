# MONOLITH — Product Requirements Document v6.1

_Supersedes PRD V1.2, V4.0, V5.0 and the Nov-2025 "Comprehensive Edition". Decision references (D-xx) point to `11_DECISION_LOG.md`._

## 1. Vision

MONOLITH is a professional-grade athletic telemetry app for iPhone and Apple Watch. It rejects gamification in favour of deterministic, explainable data: it reads recovery signals, prescribes the next session with transparent math, logs training fast, and closes the loop on nutrition and body composition, like an elite coach in a HUD.

**Design north star:** "The Kinetic Blueprint": a heads-up display for training. UX benchmark: Ladder (fluid, coach-led, minimal taps), rendered in MONOLITH's brutalist telemetry style.

**Two-sentence problem:** Serious lifters and hybrid athletes juggle a program app, a nutrition app, a wearable and spreadsheets, and none of them adjust tomorrow's session from today's recovery with math they can trust. MONOLITH unifies programming, logging, recovery and nutrition with one engine (NSOD) whose every prescription can be explained.

## 2. Users and release phases

| Phase         | Users                                                                  | Goal                                                  |
| ------------- | ---------------------------------------------------------------------- | ----------------------------------------------------- |
| Internal beta | 2 testers (the owner + one other) via TestFlight                       | Refine until "as good as the owner wants for go-live" |
| Public v1     | Intermediate/advanced gym-goers, hybrid athletes, physique competitors | Paid subscription (price TBD, see `10_COST_MODEL.md`) |

Architecture is built for public scale from day one (multi-user, RLS, auth abstraction), even though only two people use it at first.

**Personas:** (1) _The Data Lifter_ — 1+ years training, owns an Apple Watch, wants autoregulated progression. (2) _The Hybrid Racer_ — HYROX/running + lifting, manages interference. (3) _The Competitor_ — physique prep (Prep Mode, later and paid).

## 3. Scope

### 3.1 MVP (v1.0) — must-haves

| ID   | Feature                                                                                                                                                                   | Notes                                                                                          |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| F-01 | Onboarding: profile, biometrics, time zone (device's as default, user can change), objective, athlete config                                                              | Stitch: Splash, Start Your Profile, Biometric Sync, Define Your Objective, Your Starting Point |
| F-02 | Account: Sign in with Apple (+ email)                                                                                                                                     | Required by App Store if other social logins exist; D-07                                       |
| F-03 | HealthKit read (HRV, RHR, sleep stages, active/basal energy, weight, body fat) + write (workouts)                                                                         | Background delivery; D-02                                                                      |
| F-04 | Program generation: 6-week mesocycle from goal × experience × days/week                                                                                                   | Gemini proposes exercise selection; NSOD owns all numbers (D-04)                               |
| F-05 | Command Center (dashboard): readiness dial, today's workout, metabolic adherence, body-comp tracker                                                                       | Stitch: Command Center                                                                         |
| F-06 | Workouts Library: protocols by domain (Anabolic, Conditioning, Performance, Restoration), filters                                                                         | Stitch: Library                                                                                |
| F-07 | Active Session logger: 3-Block structure, set/rep/load/RPE, rest timer, AI-suggested targets greyed                                                                       | Stitch: Active Session (needs redesign, render is broken)                                      |
| F-08 | Workout Summary: time, volume, sets, avg RPE, PRs                                                                                                                         | Stitch: Workout Complete                                                                       |
| F-09 | NSOD v1 progression (RPE-driven)                                                                                                                                          | `05_NSOD_ENGINE_SPEC.md`                                                                       |
| F-10 | Readiness factor Rf v2 (HRV 40 / Sleep 30 / RPE 30, z-scores) + auto-deload                                                                                               | Ships with HealthKit (M5)                                                                      |
| F-11 | Refine button on a generated plan: plain-language adjustment                                                                                                              | Example: "focus on lagging glutes". Gemini classifies, NSOD applies (D-05)                     |
| F-12 | Nutrition Hub: daily macros, 28-day consistency heatmap (green within ±10% of target)                                                                                     | Stitch: Nutrition Hub                                                                          |
| F-13 | AI food logging by photo or text: ingredients + estimated kcal/macros, user confirms                                                                                      | From Ideas V2                                                                                  |
| F-14 | Body composition: front/side/back photos → AI BF% estimate, smoothed; manual/scan override (InBody/DEXA)                                                                  | URL-pass upload (D-09)                                                                         |
| F-15 | Mandatory body-comp check-ins (settings toggle): workout blocked until submitted or "I'll submit later" (24h window; miss → next workout locks)                           | From Ideas V2; state machine in `graphs/16_checkin_state.mmd`                                  |
| F-16 | Goal photos: take pictures to set physique goals                                                                                                                          | From Ideas V2; stored privately                                                                |
| F-19 | Exercise demos: each exercise shows a short looping demo (Ladder pattern); v1 can start with stills + cues (D-28: stills + cues at launch, the owner films demos in beta) |
| F-17 | Settings/Profile: units (kg/lb), data export, delete account, notification prefs, check-in toggle                                                                         | Required by App Store + UK GDPR                                                                |
| F-18 | Apple Watch companion: today's session, set logging, live HR, rest timer                                                                                                  | Native watchOS (D-02). Read-only today's session + live HR in M5; set logging by M8 (D-21)     |

### 3.2 v1.x (post-launch)

| ID   | Feature                                                                                                   |
| ---- | --------------------------------------------------------------------------------------------------------- |
| F-20 | Weekly Insights (Gemini): critical + motivational weekly summary with charts, photos, InBody, Health data |
| F-21 | Program import (.pdf/.docx/.xlsx/image) parsed by Gemini into the program schema                          |
| F-22 | Daily Drop: AI micro-workouts for short sessions                                                          |
| F-23 | Metabolic Adaptation engine: 14-day trend recalibrates calorie target (±5%)                               |
| F-24 | Running kinematics (power, ground contact) for hybrid auto-regulation                                     |
| F-25 | Spotify connect on summary (seen in Stitch)                                                               |

### 3.3 Premium (paywalled; free for the developer)

| ID   | Feature                                                                                                                                                                                                      | Guardrail                                                                                                                                                                         |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| F-30 | Bodybuilding Prep Mode: 5-phase cycle (Transition, Set-Point, Metabolic Building, Peak Week, Show), show database, adaptive coaching                                                                         | **Safety review required** before build (`09_COMPLIANCE_SECURITY.md` §4): no automated water/sodium manipulation ("aldosterone flush") without medical disclaimer and hard limits |
| F-31 | Clinical Recovery Diet calculator                                                                                                                                                                            | Same safety gate                                                                                                                                                                  |
| F-32 | Check-ins: pre-workout soreness (+ optional mobility set if very sore) and one post-workout rating (difficulty, pump, joint pain); drive ±1 set per exercise (2–5)                                           | D-32; NSOD spec §2a; needs Stitch screens                                                                                                                                         |
| F-33 | Mid-workout exercise swap: suggestions from the same movement pattern and the user's equipment (no AI, offline); starting weight estimated and shown greyed, editable; ask "today only" or "rest of program" | D-33; also used for joint-pain swaps                                                                                                                                              |
| F-34 | Live Activity during a workout (lock screen + Dynamic Island: exercise, set, rest timer) and a Home Screen widget (today's workout, readiness); Liquid Glass style                                           | The owner 13 Dec; ActivityKit + WidgetKit extension target                                                                                                                        |

### 3.4 Non-goals (v1)

Android; social feed or leaderboards (the V1.2 "Competitive Telemetry" idea is parked); coach marketplace; medical diagnosis of any kind; meal plans or recipes; desktop/web app (a web dashboard may come later).

## 4. Functional requirements and acceptance criteria

Each feature gets a spec card in this format; agents must satisfy every AC before a PR can pass Gate 2.

### F-04 Program generation

- **Inputs:** age, biological sex, height, weight, experience (Beginner 0–1 yr / Intermediate 1–3 yrs / Advanced 3+ yrs, D-20), days/week (2–6), goal, equipment, limitations, running base (hybrid), current 1RMs (if known).
- **Split rule:** ≤3 days → Full Body A/B/C; 4 → Upper/Lower ×2; 5–6 → PPL + Upper/Lower. Every muscle hit ≥2×/week.
- **Session rule:** 45–60 min; 5–10 min general warm-up + 8–12 min specific warm-up; 3 blocks: Heavy Compound (1–2 lifts, 3–5 min rest, RPE 8–9), Accessory Hypertrophy (3–4 movements, 60–90 s, RPE 8–9, D-31), Metabolic Finisher (1–2 movements, <30 s rest).
- **Rep schemes:** Hypertrophy 3–6×6–12 @67–85% 1RM; Strength 2–6×1–6 @85–100%; Power 3–5×1–5 @75–95%; Conditioning 15+ reps <60%.
- **Week 6 = deload.**
- **AC:** (1) Output validates against `ProgramSchema` (Zod). (2) Every load/set/rep number comes from NSOD, never from Gemini text. (3) Regenerating with identical inputs gives the same structure (seeded). (4) A Beginner never receives undulating periodization.

### F-07 Active Session

- Start Workout starts a session timer; button becomes End Workout. Exercise cards expand to set rows (load, reps, RPE). AI-suggested targets render greyed. Tapping Complete Set turns the row primary-green instantly (optimistic) and persists in the background; works offline and syncs later.
- **AC:** set completion renders in <100 ms; a killed app restores the in-progress session; RPE is required to complete a set (defaults to target).

### F-11 Refine

- Button on any generated plan → "Details of your adjustment" text box. Gemini classifies the text into a typed `RefineIntent` (see `06_AI_SPEC.md`), NSOD applies deterministic deltas, and the rest of the program stays unchanged. Explicit user text outranks biometrics (weight 1.5×) for safety ("Low back sore" → swap, never progress).
- **AC:** (1) unchanged blocks are byte-identical before/after; (2) every change shows its reason; (3) undo restores the previous version.

### F-13 AI food logging

- Photo or text → Gemini → `{items[], kcal, protein, carbs, fat, confidence}` → user edits and confirms → log. Never auto-logs without confirmation.
- **AC:** confirmation screen shows the confidence; low confidence (<0.5) prompts for portion size.

### F-14 Body composition

- Upload directly to private storage; server passes a signed URL to Gemini; result is smoothed: AI estimates can't move more than ±1.5% from the last baseline unless confirmed by a scan; a scan (InBody/DEXA) always becomes the new anchor; within 14 days of a scan, AI estimates more than 5 points off are averaged with the anchor.
- **AC:** photos are never public; deleting the account deletes all photos within 30 days.

### F-15 Mandatory check-ins

- See state machine `graphs/16_checkin_state.mmd`. **AC:** the lock can always be lifted by submitting; the toggle defaults OFF; copy avoids shame language (no dark patterns).

### F-03 / F-10 HealthKit Reads & Readiness Score (`risk:logic` — APPROVED by the owner 13 Dec 2026, D-35)

> **Status:** `APPROVED` (D-35: 5-signal weights as proposed; −15% READINESS_DELOAD; surplus disabled for the user's first 30 days with readiness data (down-only); band label follows the displayed integer score) · was `PROPOSED` · **Risk label:** `risk:logic` · **Approval gate:** the owner must review and approve the weights, floors, thresholds, and test matrix expected values below (per D-06 & NSOD Stage 7a) before any HealthKit or readiness code is written. Pure math lives in `/packages/nsod` (zero I/O); iOS reads HealthKit and passes aggregated daily scalars only.

#### 1. HealthKit read scope & aggregation (F-03)

Read-only authorization requested via explicit opt-in during onboarding (Biometric Sync) or Profile/Settings. No third-party analytics receive HealthKit data, and no raw samples are uploaded unless needed for daily readiness snapshots (UK GDPR data minimisation, `09_COMPLIANCE_SECURITY.md` §1–2).

| Signal     | HealthKit `HKObjectType`                            | Daily aggregation window (`Profile.timeZone`)                                                          | Deduplication & units                                                                                                                                                                              |
| ---------- | --------------------------------------------------- | ------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Sleep      | `HKCategoryTypeIdentifier.sleepAnalysis`            | Overnight window `20:00` prior day → `12:00` local today                                               | Merge overlapping intervals across sources before summing; minutes (`asleepDeep + asleepREM` preferred; fallback to total asleep if stages absent)                                                 |
| HRV        | `HKQuantityTypeIdentifier.heartRateVariabilitySDNN` | Overnight/morning window `20:00` prior day → `11:00` local today (fallback: latest sample within 24 h) | Arithmetic mean of valid SDNN samples in window; milliseconds (`ms`)                                                                                                                               |
| Resting HR | `HKQuantityTypeIdentifier.restingHeartRate`         | Local calendar day `00:00` → now (fallback: previous local day if within 36 h)                         | Latest Apple Health daily resting HR aggregate; beats per minute (`bpm`)                                                                                                                           |
| Steps      | `HKQuantityTypeIdentifier.stepCount`                | Previous completed local calendar day `00:00` → `23:59:59`                                             | `HKStatisticsQuery` `.cumulativeSum` (HealthKit handles Watch+iPhone deduplication); integer count                                                                                                 |
| Workouts   | `HKObjectType.workoutType()`                        | Rolling last `24 h` ending at evaluation timestamp                                                     | Exclude MONOLITH-authored workouts (matched by source bundle ID or ±5 min overlap with `WorkoutLog`) so logged strength sessions are not double-counted; duration (`min`) + active energy (`kcal`) |

- **Availability & fallback:** When `HKHealthStore.isHealthDataAvailable()` is false, or the user denies all/some read types, the app remains 100% usable with zero blocking prompts. Denied/missing streams are omitted cleanly (see §3 below).
- **Info.plist & copy:** `NSHealthShareUsageDescription` explains readiness calculation for training autoregulation. All UI copy states readiness is a fitness estimate, never a medical diagnosis (`09_COMPLIANCE_SECURITY.md` §1).

#### 2. Personal baselines & per-signal z-scores (`risk:logic`)

For each signal `i`, compute a rolling **28-day personal baseline** (days `t-28 … t-1`, excluding today) using the user's own historical daily aggregates:

- **Cold-start rule:** A signal requires at least **`7` valid baseline days** within the last 28 days to contribute. Fewer than 7 days → signal marked `calibrating` and excluded from today's composite.
- **Staleness rule:** A today-value older than **`36 h`** (for HRV, RHR, Sleep) or missing is excluded from today's composite.
- **Variance floor & clamping:** Every z-score uses a minimum physiological standard-deviation floor `sd_min` (prevents division by zero or hyper-sensitive spikes on flat baselines) and is clamped to `[-3.0, +3.0]`:
  - `z_hrv   = clamp( (HRV_today − mean_hrv) / max(sd_hrv, 5.0), -3.0, +3.0 )` _(higher HRV = better)_
  - `z_rhr   = clamp( -(RHR_today − mean_rhr) / max(sd_rhr, 2.0), -3.0, +3.0 )` _(lower RHR = better)_
  - `z_sleep = clamp( (Sleep_today − mean_sleep) / max(sd_sleep, 20.0), -3.0, +3.0 )` _(more sleep = better)_
  - `z_rpe   = clamp( -(RPE_3sess − mean_rpe) / max(sd_rpe, 0.3), -3.0, +3.0 )` _(from MONOLITH logs; lower effort-vs-target = better)_
  - `z_load  = clamp( -(AcuteLoad_24h − mean_load) / max(sd_load, 15.0), -3.0, +0.5 )` where `AcuteLoad_24h = externalWorkoutMin + (steps_prevDay / 1000) * 5` _(unusual unlogged cardio/step spikes penalise lifting readiness; sedentary days are capped at `+0.5` so inactivity never inflates readiness)_

#### 3. Composite Readiness Factor (`Rf_z`) & Display Score (`0–100`)

- **Proposed weights (awaiting the owner sign-off):**
  - `w_hrv = 0.35`, `w_rhr = 0.15`, `w_sleep = 0.25`, `w_rpe = 0.15`, `w_load = 0.10` (sum = `1.00`).
  - _Note for the owner:_ Alternative is keeping `05_NSOD_ENGINE_SPEC.md` §3's 3-term formula (`0.40·z_hrv + 0.30·z_sleep + 0.30·z_rpe`) and showing RHR, steps, and external workouts as explanatory context only. Confirm preferred option on this PR.
- **Partial-signal renormalization:** Let `S` be the set of non-stale signals with ≥ 7 baseline days, and `W = Σ_{i ∈ S} w_i`.
  - If `W ≥ 0.50`: `Rf_z = round_2dp( (Σ_{i ∈ S} w_i · z_i) / W )`, `state = READY`.
  - If `W < 0.50` (e.g., cold-start or HealthKit denied): `Rf_z = 0.00`, `state = CALIBRATING` (or `UNAVAILABLE` if HealthKit is denied and < 7 RPE sessions exist).
- **Command Center 0–100 dial:** Deterministic mapping shown on the readiness dial:
  - `readinessScore = clamp(round_half_up(75 + 15 * Rf_z), 0, 100)` when `state = READY`, else `nil` (UI displays `CALIBRATING` with day counter `n/7` or `CONNECT HEALTH` when denied).
  - Status bands (determined directly from `Rf_z` thresholds, never from the rounded integer): `PEAK` (`Rf_z ≥ +1.00`, score ~90–100), `READY` (`-0.75 < Rf_z < +1.00`, score ~64–89), `MODERATE` (`-1.50 < Rf_z ≤ -0.75`, score ~53–64), `RECOVER` (`Rf_z ≤ -1.50`, score ≤ 53).
- **NSOD v2 integration (D-06, `05_NSOD_ENGINE_SPEC.md` §3):**
  - `state != READY` → `Rf_z = 0` → NSOD v2 output MUST be bit-for-bit identical to NSOD v1.
  - `Rf_z ≤ -1.50` → triggers NSOD `READINESS_DELOAD` (`-15%` session volume/load per NSOD §3, never increases any target).
  - `Rf_z ≥ +1.00` and `z_rpe ≥ 0` → permits NSOD surplus (`+1` set within the 2–5 set cap).
  - **Safety precedence:** Scheduled Week 6 `DELOAD_WEEK` wins over everything. Explicit Refine pain/fatigue reductions outrank `Rf_z` surplus; `Rf_z ≤ -1.50` safety reductions still apply even if user text says "feeling great".

#### 4. Acceptance Criteria (AC)

- **AC1 (Read scope & permissions):** iOS requests read-only access for exactly the 5 types (`sleepAnalysis`, `heartRateVariabilitySDNN`, `restingHeartRate`, `stepCount`, `workoutType`) with clear `NSHealthShareUsageDescription`; denying any or all permissions never blocks workouts or crashes.
- **AC2 (Deduplication):** Overlapping multi-source sleep intervals are merged before summing; MONOLITH-logged workouts are excluded from `externalWorkoutMin`; steps use HealthKit's `.cumulativeSum` to avoid Watch+iPhone double-counting.
- **AC3 (Pure deterministic math):** `computeReadiness(inputs, baselines)` is a pure function in `/packages/nsod` with zero I/O; identical inputs always produce identical `Rf_z`, `readinessScore`, `band`, and per-signal attribution reasons.
- **AC4 (Cold-start & neutral parity):** With `< 7` baseline days (or `W < 0.50`, or HealthKit denied), `state` is `CALIBRATING` / `UNAVAILABLE`, `Rf_z = 0.00`, and NSOD v2 output matches NSOD v1 identically (D-06).
- **AC5 (Partial signals & staleness):** Samples older than `36 h` are ignored; if remaining valid signal weights sum to `≥ 0.50`, weights renormalize proportionally; if `< 0.50`, status falls back to `CALIBRATING`.
- **AC6 (Numerical stability & bounds):** Zero-variance baselines (`sd = 0`) use `sd_min` floors without `NaN`/`Infinity`; per-signal z-scores clamp to `[-3.0, +3.0]` (`z_load` upper-clamped at `+0.5`); `readinessScore` is always an integer in `[0, 100]`.
- **AC7 (NSOD boundaries):** `Rf_z = -1.50` triggers `READINESS_DELOAD`; `Rf_z = -1.49` does not; `Rf_z ≥ +1.00` only permits surplus when `z_rpe ≥ 0`; `READINESS_DELOAD` never increases load, reps, or sets.
- **AC8 (Timezone rollover):** Sleep, RHR, and previous-day step windows respect `Profile.timeZone` cleanly across midnight and DST transitions.
- **AC9 (Explainability & compliance):** Command Center dial shows `readinessScore` (or `CALIBRATING`), contributing drivers (e.g., "HRV −1.8 SD, Sleep −1.4 SD"), and non-medical fitness copy; no HealthKit data is sent to ads or third-party analytics.
- **AC10 (Test matrix):** All rows in the approved test matrix below pass 100% in automated unit tests, plus property tests verifying score bounds `[0, 100]`, no `NaN`, and monotonic response to worsening HRV/RHR/sleep.

#### 5. Test Matrix (`risk:logic` — the owner to approve expected columns before build)

| ID  | Scenario                         | Signals present (days ≥ 7) | z_hrv | z_rhr | z_sleep | z_rpe | z_load | Expected W | Expected Rf_z | Expected Score | Expected State / NSOD Effect    |
| --- | -------------------------------- | -------------------------- | ----- | ----- | ------- | ----- | ------ | ---------- | ------------- | -------------- | ------------------------------- |
| R01 | All signals at personal mean     | All 5 (28d)                | 0.00  | 0.00  | 0.00    | 0.00  | 0.00   | 1.00       | 0.00          | 75             | `READY` / neutral (v1 parity)   |
| R02 | Peak recovery + low effort       | All 5 (28d)                | +1.40 | +1.00 | +1.20   | +0.80 | +0.20  | 1.00       | +1.08         | 91             | `PEAK` / surplus eligible       |
| R03 | Readiness deload exact boundary  | All 5 (28d)                | -2.00 | -1.50 | -1.50   | -1.00 | -0.50  | 1.00       | -1.50         | 53 (`RECOVER`) | `READINESS_DELOAD` (−15%)       |
| R04 | Just above deload threshold      | All 5 (28d)                | -1.80 | -1.40 | -1.60   | -1.00 | -1.00  | 1.00       | -1.49         | 53             | `MODERATE` / no auto-deload     |
| R05 | Cold-start (< 7 baseline days)   | All 5 (4d only)            | —     | —     | —       | —     | —      | 0.00       | 0.00          | `nil`          | `CALIBRATING` / v1 parity       |
| R06 | HealthKit permission denied      | None (RPE 3d)              | —     | —     | —       | —     | —      | 0.00       | 0.00          | `nil`          | `UNAVAILABLE` / v1 parity       |
| R07 | Partial signals (HRV+Sleep only) | HRV, Sleep (14d)           | -1.60 | —     | -1.40   | —     | —      | 0.60       | -1.52         | 52 (`RECOVER`) | `READINESS_DELOAD` (renorm)     |
| R08 | Insufficient weight (< 0.50)     | RHR + Load only (20d)      | —     | -2.00 | —       | —     | -2.00  | 0.25       | 0.00          | `nil`          | `CALIBRATING` / v1 parity       |
| R09 | Stale biometrics (> 36 h old)    | HRV/Sleep 40h old; RPE 14d | stale | stale | stale   | -1.00 | —      | 0.15       | 0.00          | `nil`          | `CALIBRATING` (stale ignored)   |
| R10 | Zero-variance baseline (`sd=0`)  | HRV mean 60 sd 0, today 50 | -2.00 | 0.00  | 0.00    | 0.00  | 0.00   | 1.00       | -0.70         | 65             | `READY` (uses `sd_min=5.0`)     |
| R11 | Extreme outlier clamping         | All 5, HRV −8 SD, Sleep −6 | -3.00 | -3.00 | -3.00   | -3.00 | -3.00  | 1.00       | -3.00         | 30 (`RECOVER`) | `READINESS_DELOAD` (clamped)    |
| R12 | Sedentary day load cap (+0.5)    | All 5, 0 steps & 0 ext min | 0.00  | 0.00  | 0.00    | 0.00  | +0.50  | 1.00       | +0.05         | 76             | `READY` (inactivity capped)     |
| R13 | Overlapping sleep + MONOLITH WO  | 2 sleep sources + app lift | 0.00  | 0.00  | 0.00    | 0.00  | 0.00   | 1.00       | 0.00          | 75             | Merged sleep; app WO ignored    |
| R14 | Surplus blocked by high RPE      | All 5, high HRV/sleep/RPE  | +2.00 | +1.50 | +1.50   | -0.80 | 0.00   | 1.00       | +1.18         | 93 (`PEAK`)    | `PEAK` / NO surplus (`z_rpe<0`) |

_(Cards for the remaining features are filled in during M0 from the Stitch screens; each card's AC list becomes the PR checklist.)_

## 5. Non-functional requirements

| Area          | Requirement                                                                                                                                |
| ------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Performance   | Cold start <2 s; set logging <100 ms perceived; Command Center <1 s with cached data                                                       |
| Offline       | Full session logging offline; sync queue with conflict rule "device wins for sets, server wins for program"                                |
| Privacy       | Health data treated as UK GDPR special category; no third-party analytics SDKs that receive health data; HealthKit data never used for ads |
| Security      | RLS on every user table; no secrets in the client; App Attest/DeviceCheck on API calls                                                     |
| Accessibility | Dynamic Type, VoiceOver labels on every control, primary-on-black contrast ≥ 7:1                                                           |
| Units         | kg/lb toggle; store SI (kg, cm), convert at the edge                                                                                       |
| Age           | Date of birth captured (regulatory); under-18s blocked from sign-up everywhere (D-24)                                                      |
| Code          | Files ≤200 lines (D-10); pure functions for all math; 90%+ branch coverage on `nsod`                                                       |

## 6. Success metrics (beta → v1)

- Beta: 2 testers log ≥3 sessions/week for 6 weeks with zero data loss; NSOD test matrix 100% green.
- v1: D30 retention ≥35%; ≥70% of sessions logged on-watch or in-app within 10 min of finishing; AI cost per active user ≤ 15% of subscription price.

## 7. Open product questions

See `12_OPEN_QUESTIONS.md` (5 remaining, none blocking M0).

## Update 18 Dec 2026 — shipped since v6.1

Acceptance criteria for these live in the PRs and tests named; the app map (`24_APP_MAP.md`) shows where each one sits.

| Feature                | What the user gets                                                                                                                                 | Decision / PRs   |
| ---------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------- |
| Cloud backup + restore | Everything (workouts, food, program, body logs, settings) backed up; sign-out keeps data; reinstall restores                                       | D-53, #113       |
| Body tracking          | Weight trend, BF % and measurements, progress photos (on device), target and pace                                                                  | D-55, #113       |
| Coaching rules         | Suggest-only cards (C1–C9) with Apply / Not now; "too easy" check-in raises the next session (C10)                                                 | D-56, #115       |
| Fitbit support         | Fitbit owners pick Fitbit; heart rate and calories arrive through Google Health → Apple Health                                                     | D-57, #116       |
| Cost control and tiers | Every AI call priced and budgeted per tier: free (program once, 3 food logs a week), Premium, tester (full access free); clear messages at a limit | D-58, #117       |
| Prompt registry        | Every AI prompt versioned with a fixed reply format; fewer "unusable reply" errors                                                                 | D-59, #119       |
| AI meals               | Meal photos really sent to the AI; itemised breakdown kept with each meal (tap to expand)                                                          | #120             |
| Macro bars             | Dashboard and Nutrition show the same targets; green on target, amber under, red over (protein never red)                                          | #120             |
| In workout             | HOW (instructions) and DO NEXT (reorder) on exercise cards                                                                                         | #121             |
| Programs as designed   | AI programs keep their own session names and exercises for all 6 weeks; one movement per pattern; exercise count fits session length               | D-60, #121, #125 |
| Lock-screen widget     | Closes when the workout ends, greys out if forgotten, buttons never dead, brand fonts                                                              | #125             |
| Rest alerts and watch  | Alert names the real next set; permission asked at the top of the workout; Apple Watch starts reliably and on resume                               | #125             |
| Set entry              | RPE typed naturally (7, 7.5); tap clears a box (old value as hint); next sets copy the weight and reps actually done                               | #125             |
| Accurate summaries     | Deleted sets count as not done; a finished workout can't be logged twice                                                                           | #125, #126       |
| Rebuild keeps progress | Change my program keeps today's workout as the new program's first session                                                                         | #126             |
| Exercise library v2    | 87 exercises in 17 movement types with muscles, level, injury tags and cues                                                                        | D-61, #125       |
