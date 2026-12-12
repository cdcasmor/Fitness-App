# Capture: Stitch "MONOLITH 1.0" → DESIGN.md (theme "Voltage Kinetic")

_Copied from Stitch on 12 Dec 2026. Theme seed colour #D4FF00, dark mode. Stitch's own file; the adopted, reconciled version is `docs/02_DESIGN_SYSTEM.md`._

# Design System Documentation: Tactical Precision

## 1. Overview & Creative North Star

### Creative North Star: "The Kinetic Blueprint"

This design system rejects the "softness" of contemporary fitness apps in favor of a high-performance, technical aesthetic. It is modeled after heads-up displays (HUDs) and military-grade telemetry interfaces. The experience should feel like a piece of sophisticated hardware—precise, unyielding, and hyper-functional.

**The Editorial Shift:**
We move beyond the "template" look by embracing **Kinetic Asymmetry**. Instead of centered, balanced grids, use flush-left alignments paired with heavy right-side negative space. Overlap large-scale display typography with technical data modules to create a sense of depth and "digital grit." Every element must look like it was machined, not grown.

---

## 2. Colors: High-Voltage Contrast

The palette is rooted in absolute darkness to maximize the "glow" of the primary accents.

-   **Primary (#CCFF00):** Our "Hyper-Lime." Use this for critical actions and active states. It represents peak performance.
-   **Secondary (#708090):** A supporting dark tone for less prominent UI elements, chips, and secondary actions, ensuring the stark contrast is maintained. This shade of slate-gray adds a technical, metallic feel.
-   **Tertiary (#DCEFFF):** An additional accent color for highlights, badges, or decorative elements that need a subtle lift without breaking the dark theme. This light, cool tone offers a subtle data display effect.
-   **Neutral (#121212):** The absolute dark base for backgrounds, surfaces, and non-chromatic elements, foundational to the "absolute darkness" principle, providing depth over pure black.
-   **Surface Hierarchy (The "No-Line" Rule):**
    -   Prohibit 1px solid borders for sectioning. Use **background color shifts** to define boundaries.
    -   **Surface:** #0e0e0e (The foundation)
    -   **Surface-Container-Low:** #131313 (Subtle depth)
    -   **Surface-Container:** #191919 (Standard containers)
    -   **Surface-Container-Highest:** #262626 (Elevated active cards)
-   **The "Glass & Gradient" Rule:** While the system is brutalist, main CTAs should use a subtle linear gradient from `primary` (#f4ffc6) to `primary-container` (#d1fc00) at a 45-degree angle to simulate the refractive quality of a backlit LCD screen.
-   **Signature Textures:** Apply a 2% opacity "Digital Grain" or noise overlay across the `background` to prevent "flatness" and give the UI a tactile, hardware feel.

---

## 3. Typography: Technical Authority

Typography is the voice of this system. It balances aggressive energy with data-driven precision.

-   **Display & Headlines (Space Grotesk):** To achieve the "Aggressive Italic" feel, all Headlines must be set in **Bold Italic** with a letter-spacing of -0.02em. These are your "shouting" elements—commands and PR numbers.
-   **Body (Inter):** Clean, neutral, and highly legible. Used for instructions and long-form content. Keep line heights tight (1.4) to maintain the "compact" tactical feel.
-   **Labels & Data (Space Grotesk / Monospace):** All technical data (reps, weight, heart rate) must use the Label-MD/SM scale. Treat these as "readouts." Use uppercase exclusively for labels to enhance the telemetry aesthetic.

---

## 4. Elevation & Depth: Tonal Layering

In a world without sharp corners, shadows must be handled with extreme restraint to avoid looking "dated."

-   **The Layering Principle:** Depth is achieved by stacking. A `surface-container-highest` card should sit on a `surface` background. This "sharp" transition replaces the need for borders.
-   **Ambient Shadows:** For floating modals, use a "Pulse Shadow": A large 40px blur, 0px offset, using the `primary` color at 5% opacity. This creates a subtle "glow" rather than a traditional shadow.
-   **The "Ghost Border" Fallback:** If a container requires further definition (e.g., nested data inputs), use a 1px stroke of `outline-variant` (#484848) at **15% opacity**. Never use 100% opaque lines.
-   **Glassmorphism:** For top navigation bars or persistent floating buttons, use `surface-container` (#191919) at 80% opacity with a 20px backdrop-blur. This ensures the "Tactical Blueprint" beneath remains visible but legible.

---

## 5. Components: Machined Functionality

### Buttons

-   **Primary:** `primary` background, `on-primary` text. Corners should have moderate roundedness (2). High-contrast.
-   **Secondary:** Ghost style. `outline` (#757575) 1px border at 20% opacity. Text in `on-surface`. Corners should have moderate roundedness (2).
-   **Interaction:** On hover/active, the button should "glitch" or shift color slightly to `primary-dim` (#c7ef00).

### Cards & Lists

-   **Strict Rule:** Forbid divider lines. Separate list items using 8px or 16px of vertical space (Spacing Scale) or by alternating background tones between `surface-container-low` and `surface-container`.
-   **Data Visualization:** Graphs should use `primary` for the trend line with a gradient fill (10% opacity) hitting the bottom of the axis. Line charts should use moderately rounded points to match the system's roundedness (2).

### Input Fields

-   **State:** Default state is `surface-container-high`.
-   **Focus State:** A 2px bottom-only border in `primary`. No full-box focus rings.
-   **Technical Detail:** Add a small "Label-SM" tag in the top-right corner of inputs (e.g., "INPUT_01") to enhance the technical interface feel.

### Tactical Components (App-Specific)

-   **The Telemetry Strip:** A persistent, narrow container at the edge of the screen showing "System Status" (GPS, Heart Rate, Battery) in monospace font.
-   **Biometric Chips:** Small, rectangular `secondary-container` chips for "Muscle Group" or "Intensity Level" with a 1px `primary` left-side accent bar. Corners should have moderate roundedness (2).

---

## 6. Do's and Don'ts

### Do:

-   **Do** use moderate (2) corner radii for everything.
-   **Do** use aggressive horizontal white space. Push content to the edges.
-   **Do** use "primary" sparingly. It is a warning/action color, not a decorative one.
-   **Do** treat data (numbers) as the primary visual hero of the screen.

### Don't:

-   **Don't** use soft transitions or fades. Use hard cuts and sharp tonal shifts.
-   **Don't** use standard 1px borders to separate content. It clutters the technical "HUD" feel.
-   **Don't** use center-aligned text for body or headlines. Stick to a rigid left-aligned grid.
-   **Don't** use imagery with soft lighting. Use high-contrast, moody photography with deep shadows and harsh highlights.
