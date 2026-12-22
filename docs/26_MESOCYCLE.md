# 26 — Mesocycle and goal-from-target (D-73, D-74)

Owner request, 22 Dec 2026: the 6-week block should be a real mesocycle driven by the lifter's inputs, with copy that matches the plan; and when the lifter has a target, the body goal follows it.

## Mesocycle (D-73) — `Domain/Mesocycle.swift`

Effort is planned as RPE / reps in reserve (RIR = 10 − RPE; Zourdos et al. 2016, Helms et al. 2016). One table sets every row's planned RPE and the overview copy.

| Week | Phase        | Main lifts (rep max ≤ 6) | Accessories, hypertrophy/hybrid goals | Purpose                                              |
| ---- | ------------ | ------------------------ | ------------------------------------- | ---------------------------------------------------- |
| 1    | Accumulation | 7 (beginner 7)           | +0.5                                  | Build volume with reps in reserve; lock technique    |
| 2    | Accumulation | 7.5 (beginner 7)         | +0.5                                  | Same                                                 |
| 3    | Progression  | 8 (beginner 7.5)         | +0.5                                  | Add weight or reps, 1–2 in reserve                   |
| 4    | Progression  | 8.5 (beginner 8)         | +0.5                                  | Same                                                 |
| 5    | Overreach    | 9 (beginner 8.5)         | +0.5, cap 9.5                         | Hardest week; beat best numbers                      |
| 6    | Deload       | 6                        | 6                                     | NSOD deload: same sets and reps, ~15% lighter (D-31) |

- Beginners ramp more gently and stop at RPE 8.5 (less accurate effort ratings; load progression alone still works).
- Accessories go half a point closer to failure on hypertrophy-led goals (proximity to failure matters more for growth; low risk on isolation work).
- NSOD keeps owning loads, reps and sets. `ProgramStore.apply` no longer copies the last session's RPE into the next week, which had flattened every week to 8.5.
- New programs get the table from week 1. On launch, an existing program's later weeks are moved onto it; the week in progress is left alone. Restored backups keep their stored numbers.

## Goal follows target (D-74) — `Domain/GoalFromTarget.swift`

- Onboarding and Profile › Body goal ask "Do you have a target?". With one, goal and pace come from it; without one, the lifter picks a general goal.
- Target weight = the one given, else the weight a body-fat target means at today's lean mass: lean = weight × (1 − bf); target = lean ÷ (1 − target bf).
- Gap below −2% → Cut (default −0.5% BW/week); above +2% → Lean bulk (+0.25%); within ±2% → Recomp if body-fat target is ≥2 points lower, else Maintain. A chosen pace is kept when it points the right way. ETA = gap ÷ weekly change.
- Calories follow through the existing TDEE path when the goal is saved. A target-only change (same goal and pace) does not use a D-63 goal change.
- The Body screen flags a saved goal that doesn't match the target, with one tap to update it.
