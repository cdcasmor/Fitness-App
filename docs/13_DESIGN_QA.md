# 13 — Design QA: app vs Stitch (13 Dec 2026)

Source: the owner's screen recording of build v0.1.0 vs the Stitch project "MONOLITH 1.0" (Voltage Kinetic).
Goal: 1:1 with Stitch, including fonts and imagery. Each item: what's wrong → what Stitch does.

## Global

| #   | Issue                                                           | Fix                                                                                                                                                              |
| --- | --------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| G1  | Fonts fall back to SF Pro; headings aren't slanted              | Bundle Space Grotesk Bold (slanted 0.2), Inter, JetBrains Mono — **fixed in this PR**                                                                            |
| G2  | Tab bar is the iOS 26 floating glass pill, white inactive icons | Custom flat bar: full-width, black, 1 px top rule #262626, square icons, JetBrains Mono labels, inactive #708090, active #CCFF00 with a 2 px lime top indicator  |
| G3  | Back button is the round glass iOS button                       | Plain lime `←` arrow, no circle, aligned to the 16 pt margin                                                                                                     |
| G4  | No top app bar                                                  | Every tab has the Stitch bar: `≡` left, bold-italic lime `MONOLITH` wordmark centre/left, square avatar right                                                    |
| G5  | Helper text uses #484848 on black (fails contrast)              | Use #708090 for secondary text; #484848 only for outlines                                                                                                        |
| G6  | System toggles and date pickers are rounded                     | Square lime toggles (0 px radius) and a custom date field                                                                                                        |
| G7  | No imagery                                                      | Hero photos and exercise thumbnails (dark, high-contrast, duotone lime). Source: Stitch export images or Nano Banana generations; stored as asset catalog images |
| G8  | Section labels lack Stitch numbering                            | Use `01.` / `02.` prefixes and the `//` separators as in Stitch (e.g. `02. TODAY'S FUEL`)                                                                        |
| G9  | Spacing a bit loose, cards lack the lime left rule on selection | Match Stitch: 16 pt margins, 12 pt card padding, selected items get a 2 px lime left border                                                                      |

## Command Center

- C1 Missing readiness dial (big lime ring with %) and the 3 stat tiles (STRAIN / SLEEP ARC / HRV). Until M5, show the dial greyed with "CONNECT HEALTH".
- C2 Today's workout card needs the hero photo with tags (e.g. `STRENGTH` `PHASE 01`) and the title over the image.
- C3 Missing METABOLIC ADHERENCE bars (from Nutrition data — available now).
- C4 Missing BODY COMPOSITION TRACKER with the dashed "UPLOAD PROGRESS PICTURE" tile.
- C5 Week progress should use the Stitch segmented bar with day letters.

## Library

- L1 Missing search field "FILTER BY PROTOCOL OR MUSCLE" and filter chips (ALL / STRENGTH / ENDURANCE).
- L2 Missing "TODAY'S WORKOUT" hero card at the top.
- L3 "ALL PROTOCOLS" rows need square thumbnails + mono tags; FAB `+` bottom-right.
- L4 Segmented MY PROGRAM / EXERCISES is ours, not Stitch; keep but restyle as Stitch chips.
- L5 Exercise rows need thumbnails; exercise detail needs the demo image area.

## Workout Details

- W1 Needs the Stitch layout: hero image, tag chips, title, 3 stat tiles (DURATION / DIFFICULTY / EST. KCAL), PROGRAM OVERVIEW paragraph, numbered CORE OBJECTIVES, REQUIRED EQUIPMENT list.
- W2 Exercise cards: add square thumbnail; targets in mono; the "enter your working weight" hint in #708090.
- W3 Start button: full-width flat lime, pinned above the tab bar (done) — label should be bold italic.

## Active Session

- A1 Missing telemetry strip (HR · ELAPSED · ACTIVE) and `UPPER A · WEEK 01 · DAY 01` tags.
- A2 Block headers with durations (`BLOCK 01 // HEAVY COMPOUND · 18 MIN`).
- A3 Expanded exercise card with demo thumbnail; set table styling per Stitch.

## Nutrition

- N1 Heatmap: Stitch shows lime intensity cells with a legend and "CURRENT STREAK" chip; ours is all dark (correct with no data, but needs legend + empty-state copy).
- N2 `02. TODAY'S FUEL`: four bars (CALORIES / PROTEIN / CARBS / FAT) with "value / target" in mono — we show only kcal and protein.
- N3 Camera button tile (dashed) as in Stitch; AI part ships in M6.
- N0 Match Stitch Nutrition Hub 1:1 (glass tab bar/back button excepted).
- N4 Add Food sheet needs a title bar with close `×` and the Stitch input style.

## Profile / Settings

- P1 Match the new Stitch Settings screen: `SYSTEM // SETTINGS` header, grouped sections, square toggles, red-muted delete.
- P2 Edit Profile: date of birth as a Stitch-styled field, not the iOS pill.
- P3 Remove the version label (the owner, 13 Dec).

## Onboarding

- O1 Match Stitch "Goal Selection" (OVERRIDE CURRENT PROGRAM layout with expandable options) and "Athlete Setup / Your Starting Point".
- O2 Splash with the large wordmark (Sign In screen design).

## Brand (new, 13 Dec)

- B1 Logo: wordmark + monogram; then the top app bar (G4) uses it.
- B2 App icon: 1024 px master + all iOS/watchOS sizes; Stitch/Nano Banana drafts → the owner picks.

## Priorities today (the owner, 13 Dec)

1. Readiness dial (Command Center) — UI now; real data needs HealthKit (M5 logic, Rf engine).
2. Library — functional with on-device protocol data (no new backend needed for v1).
3. Workout Details — Stitch layout; duration/kcal are display estimates from sets × rest.
4. Nutrition — Stitch 1:1.
5. Images via Nano Banana using docs/15_IMAGE_PROMPTS.md.

## How we close this

1. Builder (Antigravity + Stitch MCP) pulls each screen's code from Stitch and implements it 1:1, one screen per PR, with a side-by-side screenshot in the PR.
2. Reviewer (Claude) checks against this list and the Stitch PNG; snapshot tests lock the result.

## The owner feedback — 13 Dec, 15:51 (next pass, highest priority)

- F1 Tone: remove "SYSTEM", "ONLINE", "OFFLINE", "SYNC", telemetry-speak and "M2"-style milestone labels everywhere; plain human copy. Remove section numbering ("03. WEEKLY CADENCE" → "Weekly cadence").
- F2 Type: keep Space Grotesk slanted only for titles (e.g. READY, UPPER A); body, labels and numbers use a rounder face (Inter; SF Rounded acceptable for numbers). JetBrains Mono only for tiny data labels, if at all.
- F3 Dashboard: no grey borders on tiles; separate with surface colour and spacing. Body-comp tile: no dashed border, no inner borders.
- F4 Library: ALL / STRENGTH / ENDURANCE chips must filter the list in place, not open new screens.
- F5 ≡ menu: should open an app menu (Settings, Profile, Help, Sign out (M7)); athlete telemetry belongs on Profile.
- F6 Liquid Glass: next visual pass leans into iOS Liquid Glass materials (sheets, chips, floating controls) instead of boxy cards.
- F7 Food logging is immature (search, recents, favourites, quick add, barcode later) — after F1–F5.
- F8 New feature: Live Activities / lock-screen + Dynamic Island widget during a workout (current exercise, set, rest timer), Liquid Glass style. Also a Home Screen widget (today's workout, readiness).
