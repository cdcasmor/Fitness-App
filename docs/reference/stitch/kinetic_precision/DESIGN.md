```markdown
# Design System Documentation: Technical Minimalism & Precision

## 1. Overview & Creative North Star: "The Technical Monolith"
This design system is a departure from the "loud" aesthetics of traditional dark modes. Our Creative North Star is **The Technical Monolith**—an interface that feels like a high-end Leica camera or a precision-engineered architectural blueprint. 

We move beyond the "template" look by treating negative space not as "empty" but as a structural component. By utilizing the 0px roundedness scale and Space Grotesk’s monolinear geometry, we create an experience defined by mathematical clarity, intentional asymmetry, and tonal depth. We reject the clutter of heavy borders and shadows in favor of "Negative Space Architecture," where the importance of an element is defined by the breathing room around it.

---

## 2. Colors: Tonal Architecture
The palette is rooted in deep charcoal and slate, with Electric Lime reserved as a high-frequency signal for action.

*   **Primary (Electric Lime - #C3F400):** This is a surgical tool. Use it exclusively for Primary CTAs, active states, or critical highlights. It should never be used for large surfaces.
*   **Secondary (Slate Grey - #B8C8DA):** Used for supporting information and UI elements that require distinction without high contrast.
*   **The "No-Line" Rule:** Sectioning must never be achieved with 1px solid borders. Boundaries are defined by background shifts. To separate a hero from a feature grid, transition from `surface` (#131313) to `surface-container-low` (#1C1B1B). This creates a sophisticated, "etched" look rather than a boxed one.
*   **Surface Hierarchy:** Use the `surface-container` tiers to create a "stacked paper" effect. 
    *   Main App Canvas: `surface`
    *   In-page Sections: `surface-container-low`
    *   Floating Elements/Popovers: `surface-bright`
*   **The "Glass" Rule:** For overlays (modals/tooltips), use `surface_variant` (#353534) at 70% opacity with a `24px` backdrop-blur. This keeps the UI integrated with the "Monolith" background.

---

## 3. Typography: High-Precision Editorial
We use **Space Grotesk** for its technical, slightly idiosyncratic character. It suggests engineering precision while remaining highly legible.

*   **Display Scale:** Use `display-lg` (3.5rem) and `display-md` (2.75rem) with tighter letter-spacing (-0.02em) to create an editorial impact. These are the anchors of your layout.
*   **Hierarchy of Intent:** Headlines should be high-contrast (White/`on_surface`). Body text should utilize `on_surface_variant` (#C4C9AC) to reduce eye strain and establish a clear visual hierarchy.
*   **Label Precision:** Use `label-md` and `label-sm` in all-caps with increased letter-spacing (+0.05em) for metadata or overlines. This mimics technical documentation and adds a "premium" feel.

---

## 4. Elevation & Depth: Tonal Layering
Since we have a `0px` border-radius and no standard borders, depth is managed through light and layering.

*   **The Layering Principle:** Instead of shadows, move "up" the surface scale. A card placed on `surface` should be `surface-container-low`. A nested element within that card should be `surface-container`.
*   **Ambient Shadows:** If a floating element (like a context menu) requires a shadow, it must be invisible to the untrained eye. Use the `on_surface` color at 4% opacity with a `40px` blur. It should feel like an ambient occlusion glow, not a drop shadow.
*   **The "Ghost Border":** If a UI element (like an input field) risks disappearing, use a "Ghost Border": `outline_variant` (#444933) at 20% opacity. It should provide a hint of a container without closing it off.

---

## 5. Components: Minimalist Primitives

### Buttons
*   **Primary:** `primary_fixed` (#C3F400) background with `on_primary_fixed` (#161E00) text. 0px radius. No border.
*   **Secondary:** `surface_container_highest` background with `on_surface` text.
*   **Tertiary:** Text only, using `label-md` styling. On hover, use a `surface_variant` subtle background fill.

### Input Fields
*   **Style:** No 4-sided boxes. Use a background fill of `surface_container_low` and a 1px bottom stroke using `outline_variant`.
*   **Focus State:** The bottom stroke transitions to `primary` (Electric Lime).

### Cards & Lists
*   **Rule:** Forbid divider lines.
*   **Separation:** Use the Spacing Scale. Use `spacing-10` (3.5rem) or `spacing-12` (4rem) to separate logical groups of content. 
*   **Hover State:** Cards should transition their background color from `surface-container-low` to `surface-container-high` on hover. No movement, no "lift"—only light.

### Chips
*   **Design:** Rectangular (`0px` radius). Use `surface_container_highest` for the background and `label-md` for the text. Active chips utilize the `primary` (Electric Lime) as a small 4px square indicator next to the text, rather than coloring the whole chip.

---

## 6. Do’s and Don'ts

### Do:
*   **Embrace Asymmetry:** Use the Spacing Scale (e.g., `spacing-16` for left margins and `spacing-8` for right) to create a dynamic, editorial flow.
*   **Use High-Contrast Typography:** Pair a very large `display-lg` headline with a very small `label-sm` overline to create "Visual Tension."
*   **Strict Adherence to 0px:** Every element—buttons, cards, menus—must have perfectly sharp corners.

### Don't:
*   **No Rounded Corners:** Never use `border-radius`. It breaks the "Monolith" aesthetic.
*   **No Heavy Borders:** If you think you need a border, try using a 1-step shift in `surface-container` color first.
*   **No Clutter:** If an element doesn't serve a functional purpose, remove it. Use whitespace (`spacing-20` or `spacing-24`) to denote the end of a section rather than a line.
*   **Don't Overuse Lime:** If more than 5% of your screen is Electric Lime, you have used too much. It is a signal, not a theme.

---

## 7. Spacing Logic
Spacing is our primary "layout tool."
*   **Micro-spacing (0.5 - 2):** For internal component relationships (e.g., label to input).
*   **Macro-spacing (10 - 24):** For defining the "Breathing Room" of the system. Use `spacing-20` (7rem) between major content blocks to ensure the UI feels expansive and premium.```