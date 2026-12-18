# Round 4 — approved by the owner (15 Dec 2026, 02:20)

Build in this order. One task = one branch from fresh origin/main = one PR. Follow CLAUDE.md (NSOD/TDEE own numbers, Zod on every AI response, files ≤ 200 lines, tests first, tokens only, no secrets/personal data). U0–U10, L1, C1, U7b are merged — do not redo them.

> **Status (15 Dec 2026):** all of R4-1 to R4-7 merged — #89 header, #90 alternatives, #91 change program, #92 custom goal, #93 lifestyle settings, #94/#95 rounded design + carousels + detail, #96 readiness math, #97 Apple Health dial + workouts to Health, #98 second plan. Open follow-ups: NSOD v2 applying Rf_z, Watch live mirroring of guided timers, per-sport photos, second-plan minutes in weekly insights.

## R4-1 Alternatives catalog + substitute today's workout (`feat/R4-1-alternatives`)

- "All protocols" no longer lists the user's own program days (those stay under My program / the week view). It becomes an **Alternatives** catalog of whole workouts the user can do instead of today's session: Boxing, HIIT, HYROX-style, Running (easy / tempo / intervals), Cycling, Rowing, Swimming, Yoga, Pilates, Mobility, Calisthenics, Kettlebell, Core, Recovery. Grouped in horizontal photo carousels per category with "View all" (see R4-6).
- Each alternative is a guided session: blocks with timed rounds/intervals (e.g. boxing 6 × 3 min rounds / 1 min rest with combo prompts), auto-advancing timer, haptic + sound on round change, pause, skip block. Extend `QuickSessionPlayer` (or a new `GuidedSessionPlayer`) with timed blocks; block definitions are deterministic data (Gemini may write the coaching text only).
- Tapping **Start** on an alternative when a program session is due today asks **every time**: **Replace & push** (today's planned session moves to the next training day; the rest of the week shifts; if the week overflows, drop the lowest-priority session that week and say so), **Replace & skip** (planned session marked skipped this week; NSOD gets no data for it), **Do it as an extra** (plan unchanged). Pure, tested scheduling function (`ScheduleShift`). Warn when the alternative hits the same muscles hard within 24 h of a heavy session.
- Completed alternatives log to history (QuickSessionLog or equivalent), count toward weekly cardio/minutes, never change NSOD strength numbers.
- Workout timer → **HealthKit workout session** (HKWorkoutSession on Watch / HKWorkoutBuilder on iPhone) with the right activity type (boxing, HIIT, yoga…) so it shows in Apple Fitness/Health and on the Watch. If HealthKit permission is off, run the in-app timer only.

## R4-2 "+" = Change my program / Add a second plan (`feat/R4-2-change-program`)

- The Library "+" opens a sheet with two choices:
  1. **Change my program** — confirm "Replace your current program?" → re-run the goal-related onboarding steps prefilled (goal incl. custom goal R4-3, body goal + rate, days/week, session length, equipment, experience) → AI generates a new program (AI1 route) → preview → confirm. The old program is archived (history kept, PRs kept); week counter resets to week 1.
  2. **Add a second plan** (premium flag `isPremium`, default on in debug) — pick a plan type (conditioning, running, mobility, sport-specific) → generated → runs in parallel; Today shows sessions from all active plans; weekly volume/fatigue counts both.

## R4-3 Custom goal in onboarding (`feat/R4-3-custom-goal`)

- Add "Other — describe your goal" with free text (e.g. "run a half marathon in May while keeping strength") next to the preset goals. Stored on Profile (`customGoalText`), sent to the AI program route with **all** onboarding data (biometrics, body goal + rate, activity/job, steps, training days, session length, equipment, experience, limitations, custom goal). Update `ProgramRequestSchema` + prompt; Gemini still only picks exercises/structure, NSOD sets numbers. Validate/limit length (≤ 300 chars), treat as data not instructions.

## R4-4 Settings: every non-goal onboarding input is editable (`feat/R4-4-settings-inputs`)

- Profile → Athlete & biometrics: name, date of birth, sex, height, weight, units. Profile → Lifestyle: job activity, daily steps, limitations/injuries, time zone. Equipment editable. Goal-related inputs (goal, body goal + rate, days/week, session length) change only through R4-2 "Change my program".
- Changing any TDEE input shows "Update your nutrition targets?" → recalculates via U3 (user confirms).

## R4-5 Library header buttons (`fix/R4-5-library-header`)

- Replace the cramped IMPORT/REFINE blocks: a single **✦ Refine** capsule button; Import moves into a "•••" menu next to it (also holds "Change my program"). No text wrapping at any Dynamic Type size up to XL.

## R4-6 Design polish inspired by the owner's reference recording (`feat/R4-6-design-polish`)

- Rounded corners 12–16 pt on cards, tiles, inputs; capsule shape for buttons (keep lime accent, black background, existing fonts).
- Photo-led cards: full-bleed image, bottom gradient, title + meta overlaid bottom-left; horizontal carousels with section label + "View all".
- Dashboard: replace "READY" with a personal greeting ("Hello the owner," + one short line, e.g. streak or today's session) and a Mon–Sun activity dot row (done / today / planned).
- Quieter tabs: underline-style segmented tabs (e.g. MY PROGRAM / EXERCISES) instead of filled blocks.
- Workout detail: big hero image, icon rows (duration, equipment, intensity, muscles), one pinned full-width capsule **Start workout** button; fewer ALL-CAPS (keep small mono labels uppercase only).

## R4-7 HealthKit readiness (H1) — per D-35 in docs/01_PRD.md

- Pure math in `packages/nsod` (Swift port mirrored in Domain) with the R01–R14 matrix as tests; down-only for the first 30 days; band label follows the displayed integer; `ConnectHealthRow` opens the permission flow; dial appears once calibrated.
