# MONOLITH — Roadmap v6.6 (milestones + task graph)

## Status — 18 Dec 2026

| Milestone                                                                                                                    | Status                                                                                                                                                                                                                                          |
| ---------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| M0 Foundations                                                                                                               | ✅ Done — CI gates (lint/types/tests, iOS, RLS, secrets), staging deploy, Supabase + Worker                                                                                                                                                     |
| M1 Design completion                                                                                                         | ✅ Done — Stitch screens, tokens, logo/icon, imagery; legibility pass (U0)                                                                                                                                                                      |
| M2 App shell + onboarding                                                                                                    | ✅ Done — onboarding with body goal, rate, activity, steps, TDEE safeguards, Google prefill                                                                                                                                                     |
| M3 NSOD v1 + programs                                                                                                        | ✅ Done — NSOD v1 matrix green; AI program generation (A1)                                                                                                                                                                                      |
| M4 Training loop                                                                                                             | ✅ Done — session logging, resume, history, PRs, swipe sets, plate calculator, warm-up/cool-down, weekly cardio                                                                                                                                 |
| M5 HealthKit + readiness                                                                                                     | ✅ Done — readiness (D-35/D-42), Apple Health dial + detail sheet, NSOD v2 −15 %/+1 set, steps on dashboard, watch HR/kcal on summaries                                                                                                         |
| M6 Nutrition + body comp                                                                                                     | ✅ Done — targets Calculate/Manual, food DB + barcode, AI food, live camera scans, body-comp history                                                                                                                                            |
| M7 Auth + Refine                                                                                                             | 🟡 Email code + Google done; Refine fixed (D-36); Sign in with Apple waits on the paid Apple developer account                                                                                                                                  |
| M8 Watch + beta                                                                                                              | 🟡 Watch starts the same workout (HKWorkoutSession), Skip/End on watch, interactive Live Activity, widget redesign; TestFlight waits on the paid account (see `20_RELEASE.md`)                                                                  |
| Rounds 5–6 (audit, session polish, skip/up next, program preview, nutrition week + water, terms, share, sign-out keeps data) | ✅ Done — #101–#110; UI tap-through suite in CI (`MonolithUITests`)                                                                                                                                                                             |
| Round 7 (cloud backup + restore, activity photos, body tracking, coaching rules)                                             | ✅ Done — backup D-53, photos D-54 (12 bundled), body tracking D-55, coaching rules D-56 (#113, #115), Fitbit D-57 (#116)                                                                                                                       |
| Launch plan Milestone A (cost control)                                                                                       | ✅ Done — D-58 metering, tier budgets, tester access, Flash Lite for typed food, storage clean-up (#117); ⏳ `SUPABASE_SERVICE_ROLE_KEY` GitHub secret so staging records costs                                                                 |
| Round 8 (tester feedback, 17 Dec)                                                                                            | ✅ Done — prompt registry D-59 (#119), photo meals + breakdown + traffic lights (#120), HOW / DO NEXT + D-60 guards (#121), programs as designed, widget, rest alerts, watch, set entry (#125), duplicate workouts + rebuild keeps today (#126) |
| Exercise + split library (D-61)                                                                                              | 🟡 Phase 1 done (87 exercises, #125); phases 2–4 next (`23_EXERCISE_LIBRARY.md`)                                                                                                                                                                |
| Round 9 (18 Dec: program overview, split + why it fits, one-tap photos, body goal changes)                                   | ✅ Built — D-62 overview + `program.design` 3.0.0, D-63 body goal with tier limits; Body card camera; this PR                                                                                                                                   |
| Round 10 (18 Dec: audit fixes, navigation + design rules, insights, coach, widgets, Instagram Stories)                       | ✅ Built — audit #131/#133; D-64 Today · Train · Fuel · Progress (#136); Fuel speed (#135); progress, Coach slot, widgets, recap (#140); D-65 Stories                                                                                           |
| Round 4 (alternatives, change program, custom goal, settings, design)                                                        | ✅ Done — R4-1 to R4-7 merged (#89–#98); see `18_ROUND_4.md`                                                                                                                                                                                    |

Replaces the 14-stage MONOLITH_Master_Roadmap_v3. Old stages map onto milestones (right column). Task graph: `graphs/11_task_dag.mmd`. Every task node = one GitHub issue = one branch = one PR, with acceptance criteria and a test.

| Milestone                               | Goal                                                                                               | Checkpoint (binary)                                                | Old stage |
| --------------------------------------- | -------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------ | --------- |
| **M0 Foundations**                      | Docs frozen (v6.1), decisions accepted, repo scaffolded, CI gates live, agents configured          | CI green on an empty PR; the owner signs off decisions             | 1, 2      |
| **M1 Design completion**                | Missing screens designed in Stitch; `tokens.json` → `DesignTokens.swift`; component gallery app    | Snapshot tests of 12 components match Stitch (Gemini visual check) | 3         |
| **M2 App shell + onboarding**           | iOS shell, tab bar, onboarding S00–S04 + S09, local dev user (`userId` field from day 1)           | Onboarding matches Stitch; profile saved to Supabase staging       | 4, 5      |
| **M3 NSOD v1 + programs** ⚠️ logic-risk | `packages/nsod`, program generation (A1 + NSOD), Library (S07, S11)                                | **The owner's test matrix 100% green** + adversarial review done   | 7         |
| **M4 Training loop**                    | Active Session (offline-first), Summary, Command Center wired to real data                         | Log 3 sessions offline → sync → next targets correct               | 6, 8      |
| **M5 HealthKit + readiness** ⚠️         | HealthKit read/write, background delivery, Rf v2, auto-deload, watch read-only                     | v1 regression suite still green + new Rf rows green                | 10        |
| **M6 Nutrition + body comp**            | Nutrition Hub, food photo (A3), body comp (A4) + smoothing, check-in lock, goal photos             | Eval set thresholds met; lock state machine tests green            | 9 + new   |
| **M7 Auth + Refine** ⚠️                 | Sign in with Apple, migrate dev user, Refine (A2 + heuristic matrix), undo                         | Refine eval ≥90%; RLS cross-user test green                        | 11, 12    |
| **M8 Watch + beta**                     | Watch set logging + live HR, settings/export/delete, compliance checklist, TestFlight to 2 testers | 6-week beta: zero data loss                                        | 14 (part) |
| **M9 Launch prep**                      | Paywall (StoreKit 2), cost-per-user analysis, App Store assets, privacy labels                     | Break-even model signed off; App Review submission                 | 14        |
| M10 Prep Mode (premium) ⚠️              | Bodybuilding Prep Mode after safety review                                                         | Second hand-built matrix + safety sign-off                         | 13        |

⚠️ = logic-risk milestone: adversarial builder/critic mode + hand-written expected outputs before code.

## Next up (18 Dec)

1. Library phase 2: split templates (`splits.json`) and checks.
2. Library phase 3: rules-first generator; AI picks within allowed candidates.
3. Launch plan Milestone B: feature gates (the cached tier now exists: `Entitlements`, D-63), paywall screens (Antigravity), StoreKit 2, receipt verification.
4. Clear-on-tap for food amounts and body logs (same field as sets).
5. Paid Apple account → TestFlight for testers; real email service for sign-in codes (needs a domain).

## M0 task list (historical)

| ID    | Task                                                                                                                          | Depends on  | AC / test                                                                        |
| ----- | ----------------------------------------------------------------------------------------------------------------------------- | ----------- | -------------------------------------------------------------------------------- |
| T0.1  | ✅ Decisions locked 12 Dec 2026                                                                                               | —           | Done                                                                             |
| T0.2  | Create monorepo skeleton (apps/ios, services/api, packages/*, supabase) in `Fitness-App`                                      | T0.1        | `pnpm i && pnpm test` passes                                                     |
| T0.3  | Commit `docs/` + `CLAUDE.md` + `AGENTS.md` + `CONVENTIONS.md` (PR #1 open)                                                    | —           | Files present; agents load them                                                  |
| T0.4  | GitHub Actions: lint, typecheck, unit, RLS test, gitleaks, dependency audit                                                   | T0.2        | Red on a planted secret, green otherwise                                         |
| T0.5  | Claude review Action (Gate 2) on every PR; Antigravity workspace on the Mac wired to the repo + Stitch MCP (builder)          | T0.4        | Claude review comment appears on a test PR; Antigravity opens a PR from an issue |
| T0.6  | Supabase projects (staging, prod later), Cloudflare Worker + AI Gateway skeleton, secrets set                                 | T0.1        | `/healthz` returns 200 on staging                                                |
| T0.7  | Stitch MCP connected to Antigravity (builder) and Claude Code (reviewer)                                                      | —           | Agent can list Stitch screens                                                    |
| T0.8  | Notion: Stages DB + Decision log + Open questions linked to repo                                                              | —           | Board shows M0–M10                                                               |
| T0.9a | Enrol in Apple Developer Program + install Xcode (Claude drives the Mac; the owner handles payment, Apple ID sign-in and 2FA) | —           | Xcode opens; team ID visible                                                     |
| T0.9  | Xcode project + Xcode Cloud (or fastlane) to TestFlight internal                                                              | T0.2, T0.9a | Empty app on the owner's phone                                                   |
| T0.10 | The owner hand-writes NSOD matrix v1 (can run in parallel)                                                                    | —           | 10–16 rows in fixture JSON                                                       |

## Parallel lanes

- **Design lane** (Stitch, the owner + Stitch agent): M1 can start the day decisions lock, in parallel with M0 infra.
- **Logic lane** (NSOD): T0.10 → M3 can start before M2 finishes; it's pure TS with no UI dependency.
- **Content lane** (build-in-public): every merged PR on `main` feeds the content cascade (see 08 §5).

## Added 13 Dec 2026

- **M1: Logo & app icon** (B1/B2 in docs/13): wordmark, monogram, 1024 px icon + sizes; the owner chooses from drafts.
- **M1: Imagery** via Nano Banana with reference photos and the prompt pack in docs/15.

## Future versions (not scheduled)

- **Food database instead of AI for most food logs** (the owner, 17 Dec 2026). Look up common foods, barcodes and saved meals in a nutrition database, the way MyFitnessPal and similar apps do. Keep the AI only for free-text and photo logs the database can't match. Cuts AI cost and latency further. For now, food logging stays on the AI (typed meals on Flash Lite, photos on Hydrogen, D-58). Open points when this is picked up: which database to use and its licence/cost, offline cache size, and how AI estimates and database entries are merged.
