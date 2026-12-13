# Antigravity queue (13 Dec 2026, evening)

Work top to bottom. One task = one branch `feat/<id>` = one PR. Follow CLAUDE.md, CONVENTIONS.md and docs/13_DESIGN_QA.md. Claude reviews (Gate 2) and merges when CI is green.

1. **F5 menu polish** (`feat/F5-menu-polish`): the ≡ app menu sheet shows Profile, Settings, Units, Privacy, Help, Log out (Log out asks for confirmation). Match the Stitch settings screen in `docs/reference/stitch/`.
2. **LG1 Liquid Glass pass** (`feat/LG1-liquid-glass`): replace boxy tile backgrounds on Command Center, Library and Nutrition with the iOS 26 glass material (`.glassEffect`, fall back to `.ultraThinMaterial` on iOS 18). Keep the tab-bar pill and back button as they are. Tokens only; no hard-coded colours or radii.
3. **F6 lock-screen widget glass** (`feat/F6-live-activity-glass`): Live Activity lock-screen view uses glass background, mono numerals for set/rep/rest timer.
4. **BR1 logo + app icon drafts** (`feat/BR1-logo-icon`): 3 SVG logo options in `docs/brand/` plus a 1024 px app icon set in `Assets.xcassets/AppIcon`. Voltage Kinetic palette, no gradients.
5. **M1 images 2** (`feat/M1-images-2`): remaining exercise thumbnails per `docs/15_IMAGE_PROMPTS.md`, once the Nano Banana quota resets.

Do not start M5 readiness/HealthKit logic: it is `risk:logic` and waits for a spec card.
