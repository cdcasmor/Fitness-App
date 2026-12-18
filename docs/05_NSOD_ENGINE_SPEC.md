# NSOD — Next Session Overload Driver: Engine Spec v6.1

Location: `/packages/nsod` (pure TypeScript, zero I/O, zero UI). Runs in the Worker; the iOS app shows its output. Gemini never computes or edits these numbers (D-04, LOCKED). Graph: `graphs/05_nsod_flowchart.mmd`.

**Phasing (LOCKED, D-06):** v1 = RPE-only progression (ships M3). v2 = biometric readiness factor Rf (ships with HealthKit, M5). v2 must reproduce v1 exactly when biometric inputs are neutral.

## 1. Inputs and outputs

```ts
LastExercisePerformance { exerciseId; sets; reps; loadKg; avgRpe; repMin; repMax;
                          rpeTarget; block: 1|2|3; equipment: 'barbell'|'dumbbell'|'machine'|'cable'|'bodyweight' }
Context { experience: 'beginner'|'intermediate'|'advanced'; weekInMeso: 1..6; isDeloadWeek: boolean;
          rf?: number /* v2 only */; refine?: RefineDelta[] }
NextTarget { sets; repsMin; repsMax; repsTarget; loadKg; rpeTarget; isDeload: boolean;
             rule: 'DELOAD_WEEK'|'AUTOREG_HOLD'|'MICRO_DELOAD'|'REP'|'LOAD'|'READINESS_DELOAD'|'REFINE';
             reason: string /* human readable, shown in app */ }
```

## 2. v1 rules (evaluated in order; first match wins). Decided by the owner 13 Dec 2026 (D-31)

1. **Deload week** (week 6): same sets and reps, load × 0.85 rounded to the equipment increment, `DELOAD_WEEK`. Wins over every rule below.
2. **Refine override** (if a Refine delta targets this exercise): apply it; explicit user text outranks everything below (safety-first: a "sore" intent can only reduce or swap, never progress).
3. **Too hard:** `avgRpe ≥ 9.5` (every block; accessories are now planned at RPE 8–9, D-27 superseded).
   - Beginner, first time → `AUTOREG_HOLD`: repeat last (novice effort ratings are less reliable). Needs input `prevTooHard`.
   - Everyone else (incl. a beginner twice in a row) → `MICRO_DELOAD`: same sets and reps, load × 0.95 rounded. If rounding gives no change, cut 2 reps instead (not below `repMin`); if already at `repMin`, drop one increment.
4. **Rep-driven:** if `reps < repMax` → reps + 1 (`REP`).
5. **Load-driven:** if `reps ≥ repMax` → load × (1 + step(experience)), rounded to the equipment increment; reps − 1, never below `repMin` (`LOAD`).
   - step: Beginner 5%, Intermediate 2.5%, Advanced 1.25% (LOCKED, D-19).
   - Increment: barbell 2.5 kg, dumbbell 2 kg, machine/cable 5 kg (or user-set), bodyweight → reps/tempo only.
   - **Min-increment rule:** if rounding gives no change, add one increment.
   - Rounding: nearest increment, halves up; use integer or epsilon maths (100 × 1.025 is 102.4999… in floating point).
6. **Sets:** NSOD never changes sets. Only the check-ins (§2a) do. `LOAD_VOLUME_COMP` is retired.
7. **Easy-session accelerator (proposed, Q-08):** if `avgRpe ≤ rpeTarget − 2` twice in a row → apply rule 5 even if reps < repMax.

## 2a. Check-ins (F-32; set changes only)

- **Before the workout:** soreness from the last session (none / mild / very sore). If very sore, offer an optional mobility set (accept → added to today's workout; skip → nothing changes today).
- **After the workout:** one overall rating: difficulty (too easy / about right / pushed my limits / too much), pump (low / good / great), joint pain (yes → which exercise → suggest a swap the user confirms, F-33).
- **Set rule for the next session of the same workout type:** easy + low soreness → +1 set per exercise; too much or very sore → −1 set; otherwise unchanged. Always 2–5 sets per exercise.
- Check-ins skipped → no set changes; the RPE rules still run.

## 3. v2 readiness factor Rf

Per user, 28-day rolling baseline (min 7 days of data, else Rf = neutral):

- `z_hrv = (HRV_today − mean)/sd` (higher = better)
- `z_sleep = (deep+REM_today − mean)/sd` (higher = better)
- `z_rpe = −(RPE_trend_3_sessions − mean)/sd` (higher effort-vs-load = worse, hence the minus)
- `Rf_z = 0.4·z_hrv + 0.3·z_sleep + 0.3·z_rpe`
- **Deload trigger:** `Rf_z ≤ −1.5` → volume × 0.85 (−15%) for today, rule `READINESS_DELOAD`. Resolves V4 ("±1.5 SD from the mean", direction unclear) vs V5 ("below"): only _poor_ readiness triggers.
- **Surplus:** `Rf_z ≥ +1.0` and RPE trend under target → permit Volume-driven progression (+1 set, within cap).
- Refine text outranks Rf (weight 1.5×): if the user says "feeling great" but Rf says deload, Rf still wins for _reductions_ (safety); user text wins for reductions when Rf says surplus.

## 4. Known defects in the AI Studio `nsod.ts` (do not port)

| #   | Defect                                                               | Fix in v6                       |
| --- | -------------------------------------------------------------------- | ------------------------------- |
| 1   | Advanced "deload" only set a flag; returned unchanged numbers        | Rule 3 MICRO_DELOAD             |
| 2   | Spread `...last` leaked `avgRPE`, `maxRepRange` into the output type | Explicit output object          |
| 3   | 2.5 rounding stalls light loads forever                              | Min-increment rule              |
| 4   | Adds a set on nearly every load jump (set creep)                     | Narrowed rule 6                 |
| 5   | Ignored `target_max` from the original PRD                           | Replaced by step % + caps       |
| 6   | RPE 9.5 hold collides with accessory RPE 9–10                        | Block-specific caps             |
| 7   | kg/lb ambiguous                                                      | Engine is kg-only; app converts |

## 5. Test-matrix protocol (Stage 7 protocol, kept)

- **7a (v1: drafted by Claude and approved by the owner, D-30; later versions recalibrated by the owner from real sessions):** fill `test-fixtures/nsod/matrix.v1.json`, 10–16 rows covering every rule above plus boundaries (reps exactly at repMax; RPE exactly 9.5 / 10; dumbbell rounding; deload week; advanced micro-deload). The template is below; this is domain judgement, so agents don't invent expected values.
- **7b (builder, Antigravity/Gemini):** implement `nsod.ts` + `nsod.test.ts` running every fixture. Binary pass/fail.
- **7c (adversary, Claude — a different model from the Gemini builder):** given the spec + code, propose scenarios the matrix misses. The owner decides whether each becomes a new row.
- Property tests (fast-check): load never negative; sets ≥ 1; output always within block caps; a deload never increases anything.

### Matrix template (the owner fills the expected columns)

| id  | exp | block | equip    | sets×reps @kg | avgRpe | repMin–Max | week | expected sets×reps @kg | expected rule        |
| --- | --- | ----- | -------- | ------------- | ------ | ---------- | ---- | ---------------------- | -------------------- |
| T01 | int | 1     | barbell  | 3×5 @100      | 8.0    | 3–6        | 2    | ?                      | REP                  |
| T02 | int | 1     | barbell  | 3×6 @100      | 8.0    | 3–6        | 2    | ?                      | LOAD                 |
| T03 | adv | 1     | barbell  | 4×3 @180      | 9.6    | 2–4        | 3    | ?                      | MICRO_DELOAD         |
| T04 | beg | 2     | dumbbell | 3×12 @10      | 8.5    | 8–12       | 2    | ?                      | LOAD (min increment) |
| T05 | int | 2     | cable    | 3×10 @40      | 9.8    | 8–12       | 3    | ?                      | REP (cap 10)         |
| T06 | any | any   | any      | —             | —      | —          | 6    | ?                      | DELOAD_WEEK          |
| …   |     |       |          |               |        |            |      |                        |                      |

## Update 18 Dec 2026 — in-session suggestions (not NSOD)

These are suggestions inside a workout; NSOD still sets next session's targets from what was logged.

- **After a set is finished,** later untouched sets copy that set's weight and reps. RPE then nudges the weight only: each full point above that set's target RPE is one increment lighter, each point below one heavier, at most two increments. Reps never change by themselves; bodyweight sets copy reps only; sets the lifter has typed into are never changed (`SetAutofill.afterCompletion`).
- **Readiness deload days** set today's target sets at the start; the summary counts against that target, so a deliberate light day isn't "missed sets".
