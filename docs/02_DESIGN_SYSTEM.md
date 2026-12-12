# MONOLITH — Design System v6.1 ("Tactical Precision")

Sources: Stitch project **MONOLITH 1.0** (14 frames + DESIGN.md "Voltage Kinetic / Tactical Precision", reviewed 12 Dec 2026), PRD V1.2/V4/V5, Notion Ladder requirements. Full Stitch DESIGN.md capture: `reference/STITCH_DESIGN_MD.md`.

**Rule (LOCKED, D-08):** Stitch is the canonical _visual reference library_, never a build source. Visual constants live in one token file (`DesignTokens.swift` for iOS/watchOS; `tokens.json` as the cross-platform source, also feeding any web surface). Agents import tokens and never hard-code values. UI changes are proposed in Stitch first, then implemented, never the reverse.

## 1. North star

"The Kinetic Blueprint": a HUD / military-telemetry interface. Precise, unyielding, hyper-functional. Numbers are the hero of every screen. Moody, high-contrast photography (harsh highlights, deep shadow), never soft lifestyle imagery.

**Editorial moves:** Kinetic Asymmetry (flush-left, heavy right-side negative space); oversized italic display type overlapping data modules; bracketed mono micro-labels like `[ PROTOCOL SELECTION ]`; telemetry strip (system status in mono at a screen edge).

## 2. Colour tokens

| Token                | Value                                        | Use                                             |
| -------------------- | -------------------------------------------- | ----------------------------------------------- |
| `bg.base`            | `#000000` (OLED)                             | App background                                  |
| `surface`            | `#0E0E0E`                                    | Foundation layer                                |
| `surface.low`        | `#131313`                                    | Subtle depth                                    |
| `surface.container`  | `#191919`                                    | Standard cards                                  |
| `surface.high`       | `#1F1F1F` (interpolated, confirm in Stitch)  | Inputs                                          |
| `surface.highest`    | `#262626`                                    | Elevated/active cards                           |
| `primary`            | **`#CCFF00`** "Hyper-Lime" (LOCKED, D-11)    | Critical actions, active states, readiness ring |
| `primary.dim`        | `#C7EF00`                                    | Pressed/"glitch" state                          |
| `primary.container`  | `#D1FC00`                                    | CTA gradient end                                |
| `on.primary`         | `#000000`                                    | Text on lime                                    |
| `secondary`          | `#708090` slate                              | Chips, secondary actions                        |
| `tertiary`           | `#DCEFFF`                                    | Badges, subtle data highlights                  |
| `text.primary`       | `#FFFFFF`                                    | Values                                          |
| `text.secondary`     | `#FFFFFF` @ 60%                              | Labels                                          |
| `outline.ghost`      | `#484848` @ 15%                              | Fallback borders only                           |
| `data.water`         | cyan (from Command Center, confirm hex)      | Hydration bars                                  |
| `data.fat` / `alert` | orange-red (from Nutrition Hub, confirm hex) | Fat macro, over-target                          |

**Locked (D-11, 12 Dec 2026):** `#CCFF00`. Earlier values `#C3FF00` (PRD), `#C3F400` (Mar-2026 "Technical Monolith" DESIGN.md) and `#D4FF00` (Stitch seed) are retired.

Rules: primary is a _warning/action_ colour, used sparingly. No 1px solid dividers; separate with tonal shifts or 8/16 px spacing. Optional 2% digital-grain overlay on the background.

## 3. Typography

| Role                   | Font                                           | Style                                                                                             |
| ---------------------- | ---------------------------------------------- | ------------------------------------------------------------------------------------------------- |
| Display / headlines    | **Space Grotesk**                              | Bold Italic, tracking −0.02em, uppercase for commands ("WORKOUT COMPLETE", "YOUR STARTING POINT") |
| Body                   | **Inter**                                      | Regular/Medium, line-height 1.4                                                                   |
| Labels & data readouts | **Space Grotesk / monospace (JetBrains Mono)** | Uppercase, Label-MD/SM scale, tabular numbers                                                     |

Conflict: V1.2 specified Inter Black + JetBrains Mono. Stitch (newer, and what the screens use) wins: Space Grotesk italic display, Inter body, mono for readouts. On iOS, bundle fonts and map to Dynamic Type sizes.

Scale (pt, iOS): Display 40/34/28 · Headline 24/20 · Title 17 · Body 15 · Label 12/11/10 (mono, +0.08em tracking).

## 4. Shape, depth, motion

- **Radius (LOCKED, D-11): 0 px everywhere**, including buttons and chips. Stitch's "moderate roundedness (2)" is overridden; update the Stitch theme to match.
- Depth by stacking surfaces (highest on base), no drop shadows. Floating modals: "pulse shadow" (40 px blur, primary @5%).
- Glass: top nav / floating buttons = `surface.container` @80% + 20 px blur.
- Motion: hard cuts, sharp tonal shifts; set-complete row flashes primary for 120 ms. No soft fades.

## 5. Components

| Component        | Spec                                                                                                                    |
| ---------------- | ----------------------------------------------------------------------------------------------------------------------- |
| Primary button   | Full-width, primary bg, black uppercase mono/grotesk label + `→`; optional 45° gradient `#F4FFC6 → #D1FC00` (DESIGN.md) |
| Ghost button     | `outline.ghost` 1px, `text.primary`                                                                                     |
| Input            | `surface.high`, 2px bottom border in primary on focus, tag `INPUT_01` top-right                                         |
| Segmented toggle | Two cells, active = primary fill (Metric/Imperial, Male/Female)                                                         |
| Protocol row     | Title grotesk italic + chevron; expanded state shows description + "SELECT PROTOCOL →" with primary left bar            |
| Readiness ring   | Circular gauge, primary stroke, % in display type, 3 stat tiles below (HRV trend, Sleep, RHR)                           |
| Stat tile        | `surface.container`, mono label, large value, delta in small coloured text                                              |
| Biometric chip   | `secondary.container`, 1px primary left accent                                                                          |
| Heatmap          | 7-col grid, 28 days, square tiles; primary = on target (±10%), dimmed = partial, `surface.highest` = none               |
| Macro bar        | Label + `current / target` mono + thin bar (primary, cyan, orange for fat)                                              |
| Photo card       | B&W gym image, tags (`STRENGTH`, `60 MIN`, `DAY 1`) as primary chips, title in display italic                           |
| Tab bar          | 4 tabs: DASHBOARD · LIBRARY · NUTRITION · PROFILE; mono labels; active = primary                                        |
| Telemetry strip  | Narrow mono status row (HR, battery, GPS) during active sessions                                                        |

## 6. Screen inventory (Stitch "MONOLITH 1.0")

| #   | Stitch frame                                                                                  | PRD feature | State                                                             |
| --- | --------------------------------------------------------------------------------------------- | ----------- | ----------------------------------------------------------------- |
| S00 | Sector 00: Monolith splash                                                                    | F-01        | ✅ Good                                                           |
| S01 | Prototype (clickable flow)                                                                    | —           | Reference                                                         |
| S02 | Start Your Profile (Welcome to Monolith)                                                      | F-01/F-02   | ✅ Includes Create Account; move to after onboarding (auth later) |
| S03 | Biometric Sync (height, weight, DOB, sex, metric/imperial)                                    | F-01        | ✅                                                                |
| S04 | Define Your Objective (Building Strength, Hypertrophy, Hybrid, Athletic Performance)          | F-01/F-04   | ✅                                                                |
| S05 | Command Center v1                                                                             | F-05        | ✅                                                                |
| S06 | Command Center v2                                                                             | F-05        | Duplicate of S05; ignore (D-26)                                   |
| S07 | Library (filter by protocol/muscle, All/Strength/Endurance)                                   | F-06        | ✅                                                                |
| S08 | Override Current Program (+ Generate AI Program)                                              | F-04/F-11   | ✅ Needs Refine entry point                                       |
| S09 | Athlete Config: Your Starting Point (experience, weekly commitment, weekly mileage, injuries) | F-01/F-04   | ✅                                                                |
| S10 | Nutrition Hub (heatmap, today's fuel, camera)                                                 | F-12/F-13   | ✅                                                                |
| S11 | Workout Details: "The Kinetic Method"                                                         | F-06        | ✅                                                                |
| S12 | Active Session                                                                                | F-07        | ❌ Renders blank in Stitch; **redesign**                          |
| S13 | Workout Complete                                                                              | F-08        | ✅                                                                |

### Screens still to design in Stitch (M1)

Active Session (set rows, rest timer, telemetry strip) · Refine sheet · Food camera + confirm · Body-comp capture (front/side/back guide) + result · Check-in gate/lock · Goal photos · Settings/Profile (units, export, delete account, check-in toggle) · Sign in with Apple · HealthKit permission primer · Paywall (v1) · Prep Mode (later) · **Apple Watch** (today, set logger, rest timer, HR).

## 7. Design lineage and Ladder references

| Version                                  | Source                                                                                                                      | Character                                                                   | Status                                  |
| ---------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------- | --------------------------------------- |
| v1 "The Technical Monolith"              | Mac `06 Projects/DESIGN.md` + `Monolith Design.zip` (Mar 2026): goal selection, workout details, library (mobile + desktop) | Airy "Leica / blueprint" minimalism, upright Space Grotesk, `#C3F400`, 0 px | Superseded; layouts reused as reference |
| v2 "Kinetic Precision / Voltage Kinetic" | Stitch MONOLITH 1.0 (Nov 2026)                                                                                              | Aggressive italic display, HUD telemetry, `#CCFF00`                         | **Current**                             |

**Ladder patterns to adopt** (from `Ladder Images`): section headers with duration in primary (e.g. MOVEMENT PREP · 2 min); per-exercise row with demo thumbnail, duration and reps; total vs active workout time; persistent full-width START WORKOUT bar at the bottom; replay/pause/mute controls over the demo video. Rendered in MONOLITH style: square corners, mono readouts, italic display.

## 8. Do / Don't (from Stitch, adopted)

Do: left-align everything; treat numbers as hero; use primary sparingly; push content to edges. Don't: centre body text; use soft transitions; use 1px dividers; use soft-lit imagery.
