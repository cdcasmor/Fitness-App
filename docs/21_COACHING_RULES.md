# 21 — Coaching rules (D-56, LOCKED, `risk:logic`)

Status: **LOCKED** — the owner approved C1–C9 and added C10 (17 Dec 2026). Ground truth: `MonolithTests/CoachingRulesTests.swift` (do not edit expected values).

## Principles

- Rules live in the engine (NSOD side, pure functions). No AI call, no running cost.
- **Suggest only.** A suggestion shows the reason and two buttons: Apply / Not now. Nothing changes until Apply.
- Signals: readiness (sleep/HRV), steps, check-ins (soreness, difficulty, pump, joint pain), session effort (RPE vs target). Nutrition is not a trigger (the owner, 17 Dec).
- Existing automatic rules stay as they are: D-35 readiness adjusts **today's** session; D-32 check-ins move ±1 set per exercise. Coaching rules look at **multi-day patterns** and change the **coming week**.
- Limits per suggestion: at most ±1 set per exercise, ±5% load, one week ahead. Never during a session, never in a deload week.
- At most one open suggestion at a time. "Not now" silences that rule for 7 days.

## Rules

| #   | Trigger (pattern)                                                                     | Suggestion (on Apply)                                                            |
| --- | ------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| C1  | Readiness RECOVER (≤ 53) on 3 of the last 5 days                                      | Bring the deload week forward to next week                                       |
| C2  | Readiness ≤ 63 on 4 of the last 7 days, and last 2 sessions averaged RPE ≥ target + 1 | Next week: −1 set on every accessory (main lifts unchanged)                      |
| C3  | Readiness ≥ 64 for 7 days, and last 3 sessions averaged RPE ≤ target − 1.5            | Next week: +2.5% load on main lifts (rounded to equipment increment)             |
| C4  | Steps ≥ 1.5× daily goal on 2 of the last 3 days, and a lower-body day is next         | That session: −1 set on leg accessories                                          |
| C5  | 7-day average steps < 60% of daily goal                                               | Add an optional 10-min zone-2 walk after the next 3 sessions (no lifting change) |
| C6  | Joint pain reported on the same exercise in 2 sessions in a row                       | Swap that exercise for its top alternative for the rest of the block             |
| C7  | "Very sore" before 2 sessions in the same week                                        | Next week: −1 set on the muscle groups reported sore                             |
| C8  | Difficulty "too easy" in 3 sessions in a row                                          | Next week: +1 set on the first two exercises (max 5 sets)                        |
| C9  | Fewer than half of planned sessions done, 2 weeks running                             | Switch to a program with one fewer training day per week                         |

## C10 — automatic, after each workout (the owner, 17 Dec)

A post-workout check-in of **"too easy"** adjusts the next occurrence of that session straight away,
like D-32 (no Apply needed):

- +1 set per exercise (D-32, unchanged; not when mildly sore).
- Main lifts (block 1): if NSOD did not raise the load above what was lifted, the next load is
  +2.5%, rounded to the equipment increment and at least one increment. Never in a deload week,
  never for accessories.

## Priority and details

- Order when several fire: C6 (safety) → C1 → C2 → C7 → C4 → C9 → C3 → C8 → C5.
- Early deload (C1) = next week −1 set (min 2) and −10% load on every exercise.
- C7 applies to the sessions you were sore before; C5 shows a walk note on the next 3 summaries.
- C9 opens Change program; C9 needs two full weeks of history before it can fire.
- Readiness and steps come from a 21-day on-phone history recorded when Health refreshes.
