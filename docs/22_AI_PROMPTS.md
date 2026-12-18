# MONOLITH — AI prompt registry (D-59)

Every Gemini call MONOLITH makes uses one prompt from `services/api/src/prompts.ts`. This page is its table; `test/prompts.test.ts` fails if a prompt is missing here or its version is out of date.

## Prompts

| Id                | Version | Route                      | Model (staging default)              | Purpose                                                              | Output schema (`packages/schemas`) |
| ----------------- | ------- | -------------------------- | ------------------------------------ | -------------------------------------------------------------------- | ---------------------------------- |
| `food.estimate`   | 2.0.0   | POST /v1/ai/food           | Flash Lite (typed), Hydrogen (photo) | Items and macros from a typed meal, a meal photo, or both            | `FoodAnalyzeResponseSchema`        |
| `bodycomp.photo`  | 2.0.0   | POST /v1/ai/bodycomp       | Hydrogen                             | Body-fat % from progress photos, anchored to the last measured value | `BodyCompRawEstimateSchema`        |
| `bodycomp.scan`   | 2.0.0   | POST /v1/ai/scan-extract   | Hydrogen                             | Metrics read off an InBody or DEXA printout                          | `ScanExtractResponseSchema`        |
| `program.import`  | 2.0.0   | POST /v1/ai/program-import | Hydrogen                             | A program from text, PDF or image, mapped to catalogue exercises     | `ImportedProgramProposalSchema`    |
| `program.design`  | 3.0.0   | POST /v1/ai/program        | Hydrogen                             | Weekly split and exercise choice; NSOD sets every number             | `ProgramProposalSchema`            |
| `insights.weekly` | 2.0.0   | POST /v1/ai/insights       | Hydrogen                             | Weekly review copy from pre-computed stats                           | `WeeklyInsightsNarrativeSchema`    |
| `refine.classify` | 2.0.0   | POST /v1/ai/refine         | Hydrogen                             | Lifter feedback → typed intent; NSOD applies the change              | `RefineIntent`                     |

## Rules

1. **One registry.** Routes never hold prompt text. They take `PROMPTS.<name>`; its `system` text and `output` schema travel together.
2. **The schema is the contract.** Every request sends the output schema to Gemini as `responseJsonSchema` (`ai-output.ts`), so the model is held to the exact shape. Prompts never describe JSON in prose, which is how the two used to drift apart.
3. **One reader.** Every reply goes through `parseAiOutput`: JSON, then Zod. Drift that keeps the meaning (a decimal kcal, a number sent as text, a question sent as an object) is repaired once; anything else is rejected and retried once with a reminder.
4. **Logs name the prompt and the failing fields, never values.** Each AI log line carries `prompt: "<id>@<version>"`, and a rejected reply logs field paths such as `questions.#:invalid_type(string)`. Replies can contain user data, so content is never logged.
5. **Versioning.** Any change to a prompt's text bumps its version (patch for wording, minor for new guidance, major for a changed task or schema), updates its fingerprint in `test/prompts.test.ts` and its row here, and the PR says why. Run the live suite (`live-ai` workflow) before merging a prompt change.
6. **User text never goes in a system prompt.** Only numbers and fixed labels may fill `{placeholders}`; meal text, program text and feedback go in the user turn, marked as data.

## History

- **program.design 3.0.0 (18 Dec 2026)** — schema change: the model now returns `splitType` (a fixed list: full body, upper/lower, push/pull/legs, …) and `whyItFits` (2–4 sentences, 20–220 characters each, each tying one choice to one of the lifter's answers) instead of a free-text `rationale`. The Worker still sends `rationale` (the sentences joined) so older app builds keep working. New guidance line asks for that link to the lifter's answers. Repair added: a list longer than its maximum is trimmed, not rejected. Why: testers couldn't tell which split they were on or why it suited them.

- **program.design 2.1.0 (17 Dec 2026)** — one exercise per movement pattern and a count that fits the session length, after tester feedback (pull-ups and lat pulldowns in one session, too many exercises). Enforced in code by `program-guards.ts` (D-60) whatever the model returns.

- **2.0.0 (17 Dec 2026)** — all prompts moved into the registry; JSON shapes removed from prose; schemas enforced through `responseJsonSchema`. Triggered by a photo-only food log returning 422: the model sent follow-up questions as objects where the schema expects plain text.
