# UX round 2 — approved by the owner (13 Dec 2026, 22:00)

Priority order. One task = one branch from fresh origin/main = one PR. Tokens only, native SwiftUI, files ≤ 200 lines, tests first. NSOD / deterministic formulas own every number; Gemini never sets numbers.

## U1 Sign-in (`feat/U1-signin-polish`)

- Native-looking Google and email buttons (Apple HIG style), one line on why an account is needed.
- Fix: email "Continue" must enable as soon as a valid email is typed; if it was disabled for another reason, fix that.
- Remember the last sign-in method and show it first.
- **Stay signed in:** store the Supabase session (access + refresh token) in the Keychain, auto-refresh before expiry, restore on launch. The user signs in once per device; only Log out / Delete account / a revoked refresh token sends them back to Welcome. Test: relaunch → still signed in; expired access token → silently refreshed.

## U2 Onboarding (`feat/U2-onboarding-goals-tdee`)

- Prefill from Google: name, email, photo from the Supabase user metadata after Google sign-in (editable). Age stays a quick picker.
- Progress bar + back button on every step; units defaulted from region (UK → kg, metric); trim to the fewest screens.
- New intake: overall goal (cut, recomp, lean bulk, bulk, maintain, strength), target rate (e.g. 0.25/0.5/0.75 %BW per week), activity level (job type + typical daily steps), training days and session length, plus existing biometrics.
- TDEE: Mifflin-St Jeor BMR × activity factor (+ training adjustment) in a pure, tested function (`packages/nsod` or a Swift Domain file with a matching TS port if the Worker needs it). Protein 1.6–2.2 g/kg, fat ≥ 0.6 g/kg, carbs remainder.
- Safeguards (block or warn with an explanation, tested): weight loss > 1 %BW/week; surplus > 0.5 %BW/week for non-beginners; "bulk" with an aggressive deficit or "cut" with a surplus; calories below max(BMR, 1200 kcal women / 1500 kcal men); recomp only offered at maintenance ±10 %.
- Programming goal (hypertrophy/strength) stays separate from the body goal.

## U3 Nutrition targets (`feat/U3-targets-calc-or-manual`)

- Tapping Daily targets opens a choice sheet: **Calculate for me** (U2 formula from the user's data; a ✦ Gemini line may explain the numbers in plain language but never changes them) or **Set manually** (current editor). Show the inputs used and allow edits.

## U4 Full-screen camera (`feat/U4-live-camera`)

- AVFoundation live camera, full screen, for body check-ins (front/side/back), InBody/DEXA printouts and food photos.
- Controls: shutter, upload from library, flip camera, flash, 3-2-1 self-timer (for body photos), retake/use.
- The silhouette/blocks are a translucent overlay on the live preview to guide pose and framing only.
- Permission-denied state with a button to Settings. Photos go only to the private `user_media` bucket.

## U5 AI cues (`feat/U5-ai-sparkle-transparency`)

- A small Gemini-style sparkle icon (✦, SF Symbol `sparkle` tinted with the accent token, or an original sparkle asset — do not copy Google's logo) next to every AI-powered title/button: program generation, Refine, AI food, scans, body-fat estimate, insights, import.
- Every AI result shows "AI estimate · review before saving" plus a confidence label, and stays editable before save.

## U6 Start Workout flow (`feat/U6-start-workout`)

- Today card: one big Start button, estimated duration, exercise count, "last time: 80 kg × 8" per exercise.
- Warm-up set suggestions (deterministic percentages of the working weight) and a plate calculator (bar weight + plates available, per kg/lb).

## U7 Session feel (`feat/U7-session-feel`)

- Haptics on set complete; rest timer auto-starts after a set (and drives the Live Activity); swipe a set row to complete or skip; PR detection + celebration (e1RM or rep PR) using a pure tested function.

## U8 Smarter dashboard (`feat/U8-dashboard`)

- Hide "coming soon"/milestone tiles (no M5/M6 labels anywhere); show streak, weekly sets/volume and sessions done; helpful empty states with one clear action instead of blank areas.

## Round 2b — from the owner's 21:52 screen recording (approved 22:15)

Do **U0 first** (before U1), then continue U1 → U8, then U9–U10.

### U0 Must-fix (`fix/U0-legibility-and-bugs`)

- Legibility: no text below 13 pt; secondary text contrast ≥ 4.5:1 on the dark background; brighter field placeholders. Fix the tiny grey labels, table rows and descriptions across Dashboard, Nutrition, Library, Refine, Settings. Adjust tokens, not one-off values.
- Bug: the ≡ app menu sheet opens twice (stacked). It must present once.
- Remove the remaining grey borders on Dashboard tiles (weekly target, fuel adherence, body composition).
- Use the native iOS segmented control (lime tint) for KG/LB and similar switches instead of full-lime blocks.

### U9 Layout (`feat/U9-layout`) — merge with U8 if simpler

- Dashboard: Today's workout is the top hero. The empty readiness dial becomes a slim "Connect Apple Health" row until data exists.
- Nutrition: today's calories + macro rings and Set targets at the top; the 28-day heatmap moves below and only appears after 3+ logged days.
- Replace the repeated MONOLITH wordmark header with iOS large titles per tab plus a profile avatar button; the ≡ menu moves into the avatar.
- Workout detail: exercise list first; long description collapses to 2 lines with "more".

### U10 Refine screen (`feat/U10-refine-ux`)

- Close (X) top-right like other sheets; suggestion chips wrap instead of truncating; tapping a chip fills the text box and enables Preview.

## Round 3 — the owner's notes (14 Dec 2026, 23:26)

Order after the current task: U0 → U2/U3 (finish) → L1 → L2 → C1 → rest of the U list → H1 readiness (D-35).

### L1 Library fixes (`feat/L1-library-fixes`)

- The Strength and Endurance tiles do nothing — wire every Library category tile to a working filtered list.
- Add a **Quick sessions** section for one-off workouts outside the plan: yoga flow, mobility block, conditioning/HIIT, quick full-body, core, stretch/recovery. Each is a single session (no program), loggable like any workout, saved to history, and never changes NSOD progression of the main plan.

### L2 Parallel plans (`feat/L2-parallel-plans`)

- The "+" in the workout section adds a second active plan (e.g. a conditioning plan alongside hypertrophy). Model: a user can have one primary plan plus N secondary plans; Command Center shows today's sessions from all active plans; weekly volume/fatigue counts both.
- Gate behind an `isPremium` entitlement flag (default true in debug, a paywall stub in release). Real payments come later.

### C1 Warm-up, cool-down and cardio in programming (`feat/C1-cardio-warmups`)

- Every generated session includes a warm-up (5–10 min general + movement-specific ramp sets) and a cool-down (5 min mobility/stretch).
- Weekly cardio is programmed by goal, deterministic and tested: cut 3–4 sessions (mix Zone 2 + 1 interval), recomp 2–3, maintain 2, lean bulk/bulk 1–2 short Zone 2, strength 1–2. Duration and intensity scale with experience and session length; placed on rest days or after lifting, never before heavy lower-body days.
- Cardio minutes feed the TDEE/activity estimate so targets stay consistent. NSOD still owns all strength numbers; cardio never changes them. Refine can adjust cardio, but the default plan always includes it.
