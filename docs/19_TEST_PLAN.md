# MONOLITH — Full test plan (v1, 15 Dec 2026)

Two layers: **automated** (runs on every PR) and **on-device** (Cesar, after each milestone install). Tick each box on device; anything that fails becomes an issue with a screenshot.

## Automated (CI, every PR)

| Suite                                        | Count               | Covers                                                                                                                 |
| -------------------------------------------- | ------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `packages/nsod` (vitest + fast-check)        | 54                  | NSOD v1 matrix, readiness matrix R01–R14 (D-35/D-42), readiness deload/surplus, property tests                         |
| `services/api` (vitest)                      | 38 (+ live, manual) | Every Worker route: auth (401/429), schemas, refine engine, food, program, insights, import, body comp                 |
| `packages/tokens`                            | 3                   | Design tokens → Swift                                                                                                  |
| iOS `MonolithTests` (XCTest / Swift Testing) | 177 in 47 files     | Domain logic, clients, onboarding, sessions, autofill, swaps, history, nutrition, readiness, second plan, encyclopedia |
| RLS cross-user (Supabase)                    | —                   | One user can never read another's rows                                                                                 |
| Secrets + dependency scan                    | —                   | No keys in code or history                                                                                             |
| Live Gemini (`live-ai.yml`, **manual**)      | 9                   | Real calls to refine, food, program, insights + model latency probe. Manual so CI doesn't spend the app's quota        |

## On-device checklist

### Sign-in and onboarding

- [ ] Sign out (Profile → Account) → Welcome screen appears
- [ ] Continue with Google → returns signed in; last method remembered
- [ ] Email code sign-in works; code screen accepts paste
- [ ] Fresh onboarding: goal incl. "Other goal" text, body goal + rate, activity, steps, equipment, days, TDEE targets shown
- [ ] Program is generated from onboarding (AI; template fallback message if AI is down)

### Today (Dashboard)

- [ ] "Hello <name>", week of 6, Mon–Sun dots light the real days trained
- [ ] Weekly target bar lights the same real days (not the first N)
- [ ] Today's workout card opens workout detail
- [ ] Second plan card shows when a second plan is active; starting it runs the guided timer
- [ ] Connect Apple Health → permission sheet → readiness dial (Calibrating n/7 until 7 days)

### Workout detail

- [ ] Week pills equal size; W6 has the deload arrow
- [ ] Readiness banner appears on a low (−15 % loads) or high (+1 set) day
- [ ] Tap an exercise → swap list → "This workout only" and "Rest of the program" both change the exercise and estimate the weight
- [ ] Exercise history: one stat line, chart, one row per day

### Active session

- [ ] Big workout clock; Week/Day chips without brackets
- [ ] Weight, reps and RPE all typed with the number pad; "Done" above the keyboard hides it
- [ ] Typing set 1 weight fills later empty sets; finishing a set re-suggests later sets from its reps + RPE; sets you typed in stay as typed
- [ ] Swipe right completes a set, swipe left removes it; rest timer +15 s / skip
- [ ] Mid-workout swap works; finish → summary → post check-in → next targets shown
- [ ] Kill the app mid-workout → reopen → resume prompt restores sets

### Library

- [ ] Search: keyboard has Search/Done and hides
- [ ] Alternatives carousels + View all; detail → Start → substitution prompt (replace & push / skip / extra)
- [ ] Guided timer auto-advances; finished session appears in Apple Health / Fitness
- [ ] "+" → Change my program (confirm) / Add a second plan
- [ ] Refine: a phrase returns a preview diff; apply and undo
- [ ] Exercises tab: equipment + movement chips, best 1RM shown, Add to today's workout adds it to the end of today

### Nutrition

- [ ] AI meal log from text (and from a photo) returns items to edit before logging
- [ ] Search + barcode add food; quick add; totals update
- [ ] Targets Calculate / Manual

### Body comp and profile

- [ ] Live camera check-in photos; InBody/DEXA scan extract
- [ ] Profile → Lifestyle & activity edits recalc targets banner
- [ ] Toggles look like iOS Settings toggles

### Failure modes (should explain, never just "couldn't reach")

- [ ] Airplane mode → AI says you're offline
- [ ] Gemini quota out → "AI usage limit is used up for now"
- [ ] Left open > 1 h → AI still works (token refresh)

## UI tap-through suite (added 16 Dec)

`apps/ios/MonolithUITests/AppAuditUITests.swift` runs on a simulator in CI with a fake athlete (`-uiTesting`: in-memory store, no sign-in, no network). It covers: all tabs load; Library chips filter; search + keyboard Done; Exercises encyclopedia (filter, open, Add to today); workout detail weeks + swap; start workout, log a set; Nutrition sheets; Profile rows. The set copy-down check is reported but non-blocking (simulator typing races SwiftUI focus; verified on device and by `SetAutofillTests`).

## Round 6 on-device checks (17 Dec)

- [ ] Sign out → Welcome; sign back in → history still there
- [ ] Boxing as "extra": watch starts a boxing workout; finish shows a summary; session appears in Recent sessions and the weekly target
- [ ] Summary shows Avg/Max HR and active kcal when the watch recorded the session
- [ ] Share workout → Instagram Story shows the card
- [ ] Dashboard shows steps today under the readiness dial

## Round 7 on-device checks (17 Dec)

- Sign out from the ≡ menu and from Profile: history stays. Sign back in: nothing duplicated.
- Delete the app, reinstall, sign in: workouts with sets, food, program, body logs and settings come back.
- History: long-press a workout → Delete workout → it stays deleted after signing out and in.
- Dashboard → Body: log weight a few days, set a target; the trend, pace and target date update.
- Photos: take a set, take another the same week (replaces it); photos never leave the phone.
- Library: activity cards show the matching activity photo once the `act_*` images are bundled.
