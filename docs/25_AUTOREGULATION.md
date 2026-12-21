# 25 — In-Session Autoregulation Spec (M1)

Status: **APPROVED** (20 Dec 2026) · Scope: in-session next-set suggestions only.

## 1. Boundary with NSOD

- **In-session (`SetAutofill`)** suggests load and reps for remaining untouched sets within the _current_ workout.
- **Session-to-session (`packages/nsod`)** owns all multi-session progression, deloads, and prescribed targets. `SetAutofill` never mutates `PlannedExercise` or overrides NSOD.
- **User agency:** sets the user has already completed (`done == true`) or manually edited (`touched == true`) are never overwritten.

## 2. Scientific Foundation (Verified Primary Sources)

1. **RIR-based RPE scale:** RPE 10 = 0 repetitions in reserve (RIR), RPE 9 = 1 RIR, RPE 8 = 2 RIR, with half-point increments (e.g., 8.5 = 1–2 RIR).
   - Zourdos MC et al. (2016), _Novel Resistance Training-Specific Rating of Perceived Exertion Scale Measuring Repetitions in Reserve_, J Strength Cond Res, PMID `26049792`.
   - Helms ER et al. (2016), _Application of the Repetitions in Reserve-Based Rating of Perceived Exertion Scale for Resistance Training_, Strength Cond J 38(4):42–49, PMID `27531969` (PMC4961270).
2. **RIR-adjusted e1RM & RPE load adjustment (~2–4% per RPE point):**
   - $\text{e1RM} = \text{load} \times \left(1 + \frac{\text{reps} + \max(0, 10 - \text{RPE})}{30}\right)$
   - Mike Tuchscherer, Reactive Training Systems (RTS) RPE-to-%1RM chart (_The Reactive Training Manual_).
3. **Strength load specificity vs. hypertrophy rep-range flexibility:**
   - Maximal 1RM strength is load-specific (heavy loads / low reps such as 3–6 RM produce greater 1RM gains than light/moderate loads), whereas hypertrophy is comparable across a wide spectrum of loading zones when sets are taken close to failure.
   - Schoenfeld BJ et al. (2021), _Loading Recommendations for Muscle Strength, Hypertrophy, and Local Endurance: A Re-Examination of the Repetition Continuum_, Sports (PMC7927075).
   - Autoregulated resistance training (APRE, VBRT, RPE) outperforms fixed-percentage training for 1RM strength (2025 network meta-analysis, PMC12336695).

## 3. Autoregulation Rules

| Situation                                                      | Rule                                                                                                                                                                                                                      | Safety Cap                                                              |
| -------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| **Load edited (before completion)**                            | Copy load down to later untouched, unfinished rows.                                                                                                                                                                       | None                                                                    |
| **Bodyweight (`load == nil` or `<= 0`)**                       | Copy actual reps to later untouched rows; leave load empty/unchanged.                                                                                                                                                     | Reps only                                                               |
| **Strength lift (`repMax <= 6`) beats `repMax`**               | Return next untouched set to target reps within `repMin...repMax` (`min(repMax, max(repMin, repsTarget))`, or midpoint if `repsTarget == repMin` and `repMax > repMin`) and compute load from today's e1RM at target RPE. | Max `+15%` (or `+3` increments) per set; rounded to equipment increment |
| **Hypertrophy / accessory (`repMax > 6`) or `reps <= repMax`** | Keep actual reps (double progression).                                                                                                                                                                                    | —                                                                       |
| **Inter-set fatigue drift**                                    | Expect up to `+0.5` RPE rise per set at a fixed load. Any miss smaller than 1 RPE point (including `+0.5` drift) keeps the load unchanged.                                                                                                        | No adjustment within `+0.5` RPE                                         |
| **RPE miss (`                                                  | actualRPE - targetRPE                                                                                                                                                                                                     | >= 1.0`)**                                                              | Nudge load ~3% per RPE point (or 1 equipment increment per full RPE point, whichever is larger in step terms), down when harder, up when easier. | Capped at `±2` equipment increments per set; never change reps and load in the same direction silently |
| **RPE empty or `<= 0`**                                        | Treat as target RPE (no RPE-based load nudge; copy actual load/reps).                                                                                                                                                     | —                                                                       |
| **Equipment increment `== 0`**                                 | Round computed load to nearest `0.5` kg (or integer when >= 20 kg).                                                                                                                                                       | Max `±10%` on RPE nudge                                                 |

## 4. User Messaging

Whenever `afterCompletion` changes load or reps on the next untouched set, display a single-line explanation on the exercise card, e.g.:

- Strength rep-range return: `10 reps @ 8.5 → est. 1RM 69 kg → next: 57.5 kg × 5 @ 8.5 to stay in your strength range.`
- RPE load nudge: `RPE 9.5 vs 8 target → next: 95 kg × 5 to manage fatigue.`

## 5. Completion Path Parity

All four completion paths — (1) checkbox tap, (2) swipe-right on `SetRow`, (3) Apple Watch "Set done", and (4) Live Activity "Set done" — plus editing a completed set invoke `ActiveSessionModel.ExerciseDraft.autofill(after:completed:)` so every path produces the identical next-set suggestion and explanation.

## 6. Worked Examples (Table-Test Ground Truth)

| Planned                    | Completed Set      | Equipment Inc | Next Untouched Set  | Policy                                |
| -------------------------- | ------------------ | ------------- | ------------------- | ------------------------------------- |
| 3–6 × RPE 8.5 (Strength)   | `50 kg × 10 @ 8.5` | `2.5 kg`      | `57.5 kg × 5 @ 8.5` | Strength e1RM return to range         |
| 3–6 × RPE 8.0 (Strength)   | `100 kg × 5 @ 8.5` | `2.5 kg`      | `100 kg × 5 @ 8.0`  | Fatigue drift (+0.5 RPE tolerated)    |
| 3–6 × RPE 8.0 (Strength)   | `100 kg × 5 @ 9.5` | `2.5 kg`      | `95 kg × 5 @ 8.0`   | RPE +1.5 → −2 steps                   |
| 3–6 × RPE 8.0 (Strength)   | `100 kg × 5 @ 6.0` | `2.5 kg`      | `105 kg × 5 @ 8.0`  | RPE −2.0 → +2 steps                   |
| 8–12 × RPE 8.5 (Accessory) | `20 kg × 14 @ 8.5` | `2.0 kg`      | `20 kg × 14 @ 8.5`  | Double progression (keep actual reps) |
| Bodyweight 8–12            | `nil × 12 @ 8.0`   | `0 kg`        | `nil × 12 @ 8.0`    | Bodyweight reps only                  |

## 7. Baseline Prescription, RPE Sanity Check & Bidirectional Weight-to-Rep (Feedback #15 & #16)

- **Baseline midpoint prescription (Feedback #15):** Uncalibrated Week 1 / `loadKg == 0` exercises start at the rep-range midpoint (`ceil((repMin + repMax) / 2)`, e.g. `6–10 → 8`, `3–6 → 5`, `3–5 → 4`, `8–12 → 10`) instead of `repMin`, giving a reliable first-session calibration set.
- **Non-blocking RPE sanity check (`RpeSanityCheck`, Feedback #15):** On set completion, compare the implied RIR-adjusted e1RM against the prior completed set in the same exercise (flagging `≥ +10%` jumps or `≤ −15%` drops) and against the last logged session's best e1RM (flagging `≥ +15%` jumps). Surface a dismissible amber nudge on `ExerciseCard`; never silently overwrite the user's logged weight, reps, or RPE.
- **Bidirectional weight → reps adjustment (Feedback #16):** When the user edits weight on an upcoming/unlocked set without having manually edited its reps (`repsTouched == false`), dynamically recalculate suggested reps from today's reference e1RM (latest completed set, or planned baseline e1RM) to keep target RPE stable, bounded sensibly around the prescribed rep range. Manually edited reps are never overwritten.
