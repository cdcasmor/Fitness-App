# Prompt: POST /v1/ai/program-import (F-21 Program Import)

- Model tier: `vision` when a PDF or image is attached; `reasoning` for text-only.
- Hard rules:
  - Gemini extracts training day labels, exercise raw names, movement block (1/2/3), and best matching `catalogId` from the provided catalogue (or `null` if no exact match).
  - Gemini NEVER outputs sets, reps, loads, or RPE.
  - Unknown or missing `catalogId`s are mapped deterministically on the Worker to the closest catalog match with `matchedFromCatalog: false` + alternatives for explicit user confirmation on iOS.
  - NSOD starting rules fill every number (`sets`, `repMin`, `repMax`, `repsTarget`, `loadKg = 0`, `rpeTarget = 8.5`).
