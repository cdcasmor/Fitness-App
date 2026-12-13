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
             rule: 'DELOAD_WEEK'|'AUTOREG_HOLD'|'MICRO_DELOAD'|'REP'|'LOAD'|'LOAD_VOLUME_COMP'|'READINESS_DELOAD'|'REFINE';
             reason: string /* human readable, shown in app */ }
```

## 2. v1 rules (evaluated in order; first match wins)

1. **Deload week** (week 6): sets × 0.6 (round down, min 1), load × 0.9, `DELOAD_WEEK`.
2. **Refine override** (if a Refine delta targets this exercise): apply it; explicit user text outranks everything below (safety-first: a "sore" intent can only reduce or swap, never progress).
3. **Autoregulation:** `avgRpe ≥ hardCap(block)`
   - Advanced → `MICRO_DELOAD`: sets − 1 (min 1), load × 0.90.
   - Others → `AUTOREG_HOLD`: repeat last.
   - `hardCap` = 9.5 for blocks 1 and 3; **10 for block 2** (Accessory is _programmed_ at RPE 9–10, so 9.5 would hold every accessory forever, a bug in the old code). D-27.
4. **Rep-driven:** if `reps < repMax` → reps + 1 (`REP`).
5. **Load-driven:** if `reps ≥ repMax` → load × (1 + step(experience)), rounded to the equipment increment; reps reset to `repMin` (`LOAD`).
   - step: Beginner 5%, Intermediate 2.5%, Advanced 1.25% (LOCKED, D-19; replaces the conflicting "weekly %" multipliers in older docs).
   - Increment: barbell 2.5 kg, dumbbell 2 kg, machine/cable 5 kg (or user-set), bodyweight → reps/tempo only.
   - **Min-increment rule:** if rounding gives no change, add one increment (fixes the old bug where a 10 kg dumbbell × 1.025 rounded back to 10 kg forever).
6. **Volume compensation (narrowed):** add one set only if the load jump makes total workload drop by >20% _and_ the block's set cap isn't reached (fixes old set-creep, which added a set on almost every load jump). Rule `LOAD_VOLUME_COMP`.
7. **Easy-session accelerator (proposed, Q-08):** if `avgRpe ≤ rpeTarget − 2` twice in a row → apply rule 5 even if reps < repMax.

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

- **7a (v1: drafted by Claude and approved by Cesar, D-30; later versions recalibrated by Cesar from real sessions):** fill `test-fixtures/nsod/matrix.v1.json`, 10–16 rows covering every rule above plus boundaries (reps exactly at repMax; RPE exactly 9.5 / 10; dumbbell rounding; deload week; advanced micro-deload). The template is below; this is domain judgement, so agents don't invent expected values.
- **7b (builder, Antigravity/Gemini):** implement `nsod.ts` + `nsod.test.ts` running every fixture. Binary pass/fail.
- **7c (adversary, Claude — a different model from the Gemini builder):** given the spec + code, propose scenarios the matrix misses. Cesar decides whether each becomes a new row.
- Property tests (fast-check): load never negative; sets ≥ 1; output always within block caps; a deload never increases anything.

### Matrix template (Cesar fills the expected columns)

| id  | exp | block | equip    | sets×reps @kg | avgRpe | repMin–Max | week | expected sets×reps @kg | expected rule        |
| --- | --- | ----- | -------- | ------------- | ------ | ---------- | ---- | ---------------------- | -------------------- |
| T01 | int | 1     | barbell  | 3×5 @100      | 8.0    | 3–6        | 2    | ?                      | REP                  |
| T02 | int | 1     | barbell  | 3×6 @100      | 8.0    | 3–6        | 2    | ?                      | LOAD                 |
| T03 | adv | 1     | barbell  | 4×3 @180      | 9.6    | 2–4        | 3    | ?                      | MICRO_DELOAD         |
| T04 | beg | 2     | dumbbell | 3×12 @10      | 8.5    | 8–12       | 2    | ?                      | LOAD (min increment) |
| T05 | int | 2     | cable    | 3×10 @40      | 9.8    | 8–12       | 3    | ?                      | REP (cap 10)         |
| T06 | any | any   | any      | —             | —      | —          | 6    | ?                      | DELOAD_WEEK          |
| …   |     |       |          |               |        |            |      |                        |                      |
