# MONOLITH — Full test plan (v1, 15 Dec 2026)

Two layers: **automated** (runs on every PR) and **on-device** (the owner, after each milestone install). Tick each box on device; anything that fails becomes an issue with a screenshot.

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

## Round 8 on-device checks (18 Dec)

- **Programs:** Library → Change my program (answers prefilled). After a workout today: the new program starts at session 2. Program preview shows the program's own session names; no exercise twice; no pull-up + lat pulldown together; count fits the session length.
- **Lock screen:** start a workout → Live Activity shows brand fonts. End it → the activity disappears. Discard from the "in progress" banner → it disappears. Leave one idle 20 min → it greys out with no buttons.
- **Rest alert:** finish the last set of an exercise, lock the phone → the alert names the _next_ exercise and set. First workout shows the "Get a buzz when rest is over" card.
- **Watch:** Profile → Wearable shows the watch status line; starting a workout starts it on the watch, also after Resume.
- **Sets:** tap a weight → it clears with the old value faint; type or tap away. RPE: 7 stays 7, 7 then 5 → 7.5. Finish a set with 10 reps → the next sets show 10 reps and the same weight. Delete a set → summary says 1 planned set not done.
- **Workouts:** finish a workout, lock the phone on the summary, reopen later → no "in progress" banner and no second copy in History.
- **In workout:** HOW opens instructions; DO NEXT moves an exercise up and the alert, widget and watch follow it.
- **Food:** photo-only meal returns items; logged meal expands to show them; dashboard and Nutrition macro bars match, with green/amber/red.

## Round 10 on-device checks (18 Dec)

- Tabs read Today · Train · Fuel · Progress; the avatar opens the menu on every tab, Settings has a back button.
- Today shows five blocks: rings + week, workout (readiness as one line), Coach, Fuel, Body. Rings show "No data" without Health.
- Coach: step through items with ‹ ›; "Not now" hides an item; calorie Apply respects the monthly allowance.
- Fuel: + ADD FOOD → Photo opens the AI meal log; after 3 pm with protein short, Close your macros suggests your own foods and + logs one; long-press a meal → Log again / Save as meal; ••• → Copy yesterday's meals.
- Meal photo: after the estimate, the photo is gone from storage (Supabase › Storage › user_media/<you>/food).
- Progress: month recap (share), strength rows → chart, PR list, milestones (tap → share), body, weekly insights, heatmap, workouts.
- Summary: Instagram Story opens Instagram's story editor with the card; More opens the share sheet.
- Widgets: add "Fuel left today" and "Streak & next workout"; log food and check the numbers update; at midnight eaten resets.
- Update over an existing install: the app opens with all data (versioned local store).

## Round 11 on-device checks (20 Dec, Handoff M1–M12)

- **M1 Autoregulation:** On a strength lift (`3–5` or `3–6` reps), beat `repMax` → next untouched set returns to prescribed range with e1RM-adjusted load (capped at `+15%` / `+3` increments) and shows a 1-line note; on a hypertrophy lift (`8–12` reps), beat reps → next untouched set keeps actual reps. Complete a set from Watch or Live Activity → same autofill runs. Kill & resume mid-workout → user-touched sets stay untouched by autofill.
- **M2 AI Reliability:** Meal photo/text estimate shows elapsed seconds, "Taking longer than usual" after 20 s, cancels cleanly when dismissed, and retries once on transient 502/503/504 with Retry button.
- **M3 Live HR & Widget Fonts:** Active session shows live HR via Watch or HealthKit fallback (hidden when unavailable); Lock Screen / Dynamic Island shows HR badge and custom brand fonts across all widgets.
- **M4 Branding:** Home screen icon, widgets, Watch app, and HealthKit/Camera permission prompts read **Monolith** (title case).
- **M5 Today Rings:** Today shows **Readiness** (`#CCFF00`), **Protein** (`#34D399`), **Steps** (`#38BDF8`), **Sleep** (`#A78BFA`) rings; redundant compact Readiness card is gone.
- **M6 Body Chart & Log:** Body card shows inline interactive Weight / Body fat chart with tap/scrub readout; Body Log sheet allows saving any single field and flags only out-of-range non-empty entries.
- **M7 Program Overview:** New hypertrophy programs use `6–10` reps for Block 1; Program Overview shows periodization badge, fractional weekly sets per muscle (`1.0` primary / `0.5` secondary) with `LOW`/`HIGH` flags, derived rep-range copy, and 6-week phase/RPE breakdown.
- **M8 Train Carousel:** Train › Today's workout swipes horizontally: Completed (left) · Today (center, default) · Upcoming (right); tapping opens the matching log or workout detail; VoiceOver adjustable action works.
- **M9 Session Ergonomics:** Header actions (`HOW`, `SWAP`, `SKIP`, `DO NEXT`) stay single-line; swipe-left or long-press an exercise removes it with confirmation + Undo banner; set fields have 44pt targets and a keyboard toolbar (`−/+` load by equipment increment, `Next`, half-step RPE chips, `Done`).
- **M10 Fuel & Progress FABs:** Fuel has a floating `+` opening Add Food; Progress has a floating `+` opening Manual log / Photo AI (`±3–5%` range & lighting caveats) / InBody–DEXA scan; body check-ins sync to cloud backup (`backup_items`).

## Round 12 on-device checks (22 Dec, polish)

- **Body card (Today and Progress):** switch Weight ↔ Body fat: the big number, its weekly change and the note change with it (body fat shows `%` and its source; "—" with a hint when none). The chart starts at the first entry with no empty days; one entry shows a hint, not an empty line.
- **+ menus:** every + (Today body camera, Fuel, Progress, Train) blurs the screen and stacks options; × and tapping outside close it; each option opens the right screen (Fuel: barcode scanner, meal photo, Quick add, search). "+ ADD FOOD" still opens search. The last card on Fuel/Progress/Train scrolls clear of the +.
- **Weekly insights:** HARD SETS tile with change vs last week; each lift shows est. 1RM with ↑/↓/SAME/FIRST TIME and "X of Y lifts improved". The AI summary doesn't quote tonnage (after the Worker deploy).
- **Your month:** Workouts · Hard sets · PRs · Time on one row; share card leads with the same four.
- **Strength:** est. 1RM line in body type like Milestones; change says "since start".
- **Workout clock:** big clock = total time; during rest "Rest m:ss / target", amber when over; bar + "Lifting x% · plan ~y%"; summary shows the Rhythm card.
- **+ menus (round 12b):** Fuel and Progress menus open beside the button (not the top-left); Today's rows stay on screen with the × visible. "Body scan photos" opens the camera straight away and moves on to side and back.
- **Program overview:** "6 days a week. Upper A · Lower A · … : upper and lower body each 3× a week"; each week shows its phase, effort and a one-line purpose; next week's sessions show the new planned RPE.
- **Goal follows target:** Profile › Body goal asks "Do you have a target?"; a 102 kg target from 112.5 kg shows Cut −0.5%/week, about 19 weeks; saving updates calories. Body screen flags a goal that doesn't match the target.

## Round 13 on-device checks (schedule, D-77)

- **One week everywhere:** Today, Train, Progress and the weekly review show the same week and the same "x of y"; the review says "so far" while the week runs and shows last week until the first workout of a new one.
- **Rest today:** the button under today's workout moves it to the next free day; "Undo rest" puts it back; nothing is counted as done.
- **No room left:** a second rest on a 6-day plan shows Push / Drop the last one / Skip one, with one recommended.
- **Week away:** after 7+ days without a workout Today offers "Ease back in" or "Repeat the week".
- **Training days:** Your program > Training days; the days off show as rest days and reminders follow.
