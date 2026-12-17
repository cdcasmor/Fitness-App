# MONOLITH — Exercise and split library (D-61)

**Status:** phase 1 built (17 Dec 2026); phases 2–4 planned.
**Why:** tester programs paired pull-ups with lat pulldowns and had too many exercises. The AI was designing whole programs from a 25-exercise list and we cleaned up after it. We want programs built from a categorised library and split templates, with the AI choosing inside those limits.

## 1. Exercise library (phase 1, done)

One file, `packages/exercises/src/library.json`, is the only place exercises are defined. `pnpm --filter @monolith/exercises build` generates:

- `apps/ios/Monolith/Domain/ExerciseLibrary.generated.swift`: `Pattern`, `ExerciseCatalog.all/info/version`, `ExerciseCues.all`
- `services/api/src/catalog.generated.ts`: `LIBRARY`, `LIBRARY_VERSION`

Generated files are never edited by hand, and a test fails if they're out of date.

| Field                                         | Meaning                                                                                        |
| --------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| `id`                                          | Stable forever; history, PRs and programs reference it                                         |
| `pattern`                                     | The category. One of 17 movement patterns (vertical pull, hinge, hip thrust, chest fly, core…) |
| `equipment`                                   | barbell, dumbbell, machine, cable, bodyweight                                                  |
| `since`                                       | Library version that added it (see compatibility)                                              |
| `mechanics`, `level`, `unilateral`, `fatigue` | Compound or isolation; beginner/intermediate/advanced; one side; systemic cost 1–3             |
| `primary`, `secondary`                        | Muscles                                                                                        |
| `avoidWith`                                   | Limitation tags: knee, lowerBack, shoulder, elbow, wrist                                       |
| `cue`                                         | Setup, three cues, common mistake (shown by the HOW button)                                    |

**Version 2:** 87 exercises (the 25 originals plus 62), 17 patterns.

**Checks** (`packages/exercises/test`, `ExerciseLibraryTests`):

- ids are unique;
- the original 25 stay first and in order, as version 1;
- every field value is valid;
- every main pattern has an option for each equipment setup (full gym, dumbbells at home, bodyweight only);
- every pattern has at least one exercise;
- the generated files match the JSON.

**Compatibility:** apps send `catalogVersion` with program and import requests. Installs from before the library send none and are treated as version 1. The server only offers, and only accepts, exercises with `since ≤ catalogVersion`, so an older app is never given an exercise it can't show.

**Content rules:** we write our own names, cues and categories. If we seed from an open dataset, its licence is checked and any required attribution added before anything is copied.

## 2. Split library (phase 2)

`packages/exercises/src/splits.json`, generated the same way. A split is sessions made of **slots**, not exercises:

```
Upper / Lower (4 days)
  Upper A: [horizontalPush main] [verticalPull main] [horizontalPush accessory] [horizontalPull] [lateralRaise] [elbowFlexion|elbowExtension]
  Lower A: [squat main] [hinge accessory] [lunge] [kneeFlexion] [calf]
```

- Each slot has a pattern (or a short list of patterns), a block (main/accessory/finisher), and optionally a level or mechanics.
- The split decides how many of each pattern a session gets. That's where "one per category" lives: it's the default, and a back day can ask for two pulls on purpose.
- First set: full body 2–3 days, upper/lower 4, push/pull/legs 3 and 6, bodybuilder 5, minimal 2-day, strength + running hybrid.
- Each split lists who it fits: days per week, experience, goals, session length.
- The starter template becomes one of these splits.

## 3. Rules-first generator (phase 3)

1. **Eligible splits:** filter by days per week, experience, goal and session length.
2. **Candidates per slot:** library exercises that match the slot's pattern, the lifter's equipment and level, and aren't tagged `avoidWith` for their stated limitations.
3. **Choose:**
   - With no AI, take the best-ranked candidate (variety across the week, fatigue budget per session). This always produces a full program, offline and free.
   - With AI, Gemini picks one split and one candidate per slot, using the free-text goal and limitations, and writes the rationale. The reply schema restricts each slot's answer to that slot's candidate ids (`responseJsonSchema` enum, D-59), so it can't name anything else.
4. **NSOD** sets every number, as now. D-60 guards stay as a last check.
5. **Gaps:** if no candidate fits a need, the AI flags the gap (`gap: "landmine row for shoulder-friendly pulling"`). Gaps are logged for us to add to the library; nothing is invented at runtime.

The generator lives in a TS package used by the API. A Swift port for offline use is checked against the same test fixtures, the way NSOD is.

## 4. Growth and screens (phase 4)

- Grow the library to 200+ from logged gaps and tester requests.
- Antigravity builds an exercise browser with filters (pattern, equipment, muscle), split picking in onboarding and Change my program, and exercise photos (W8.2).

## Ownership

Claude builds the library, generator, checks and AI changes. Antigravity builds the screens. Each phase is its own PR with tests.
