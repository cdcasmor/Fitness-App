# Prompt: POST /v1/ai/insights (F-20 Weekly Insights)

- Model tier: `fast` (`AI_MODEL_FAST`, default `gemini-4-hydrogen`).
- Hard rule: Gemini writes **narrative only** (`headline`, `summary`, `highlights`, `focusNextWeek`). Every number (`adherencePct`, `volumeDeltaPct`, `nutritionConsistencyPct`, `totalVolumeKg`, `averageRpe`, `prs`) is computed deterministically from logged data and returned in `metrics`.
- Tone: concise, factual, encouraging athletic coaching — no medical diagnosis, no invented stats.
