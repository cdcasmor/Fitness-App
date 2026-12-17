/**
 * POST /v1/ai/refine (A2/F-11): classifies free text into RefineIntent via Gemini Fast tier,
 * validates with Zod (1 retry on invalid JSON), and delegates deltas to deterministic refine-engine.
 */

import { RefineIntent, type RefineRequest, RefineRequestSchema } from "@monolith/schemas";
import type { Context } from "hono";
import { type Meter, meterOf } from "./ai-gate";
import { geminiText, parseAiOutput, structuredConfig } from "./ai-output";
import { geminiFetch } from "./gemini";
import type { AppEnv, Env } from "./index";
import { PROMPTS, promptTag } from "./prompts";
import { applyRefineIntent } from "./refine-engine";

const rateHits = new Map<string, number[]>();

export function resetRefineRateLimitsForTests(): void {
  rateHits.clear();
}

async function classifyWithRetry(
  env: Env,
  model: string,
  req: RefineRequest,
  meter?: Meter | undefined,
): Promise<
  | { ok: true; intent: RefineIntent }
  | { ok: false; status: 502 | 422 | 429; error: string; upstream?: number }
> {
  const urlFor = (m: string) =>
    `https://generativelanguage.googleapis.com/v1beta/models/${m}:generateContent`;
  const input = JSON.stringify({
    userText: req.text,
    exerciseIds: [...new Set(req.slots.map((s) => s.exerciseId))],
    recentAvgRpe: req.recentAvgRpe ?? null,
  });

  let parts = [{ text: `INPUT_JSON:\n${input}` }];
  let issues: string[] = [];
  for (let attempt = 0; attempt < 2; attempt++) {
    const res = await geminiFetch(
      urlFor(model),
      {
        method: "POST",
        headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY ?? "" },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: PROMPTS.refineClassify.system }] },
          contents: [{ role: "user", parts }],
          generationConfig: structuredConfig(PROMPTS.refineClassify.output),
        }),
      },
      undefined,
      meter,
    );
    if (!res.ok)
      return res.status === 429
        ? { ok: false, status: 429, error: "ai_quota", upstream: 429 }
        : { ok: false, status: 502, error: "ai_upstream_error", upstream: res.status };
    const parsed = parseAiOutput(RefineIntent, geminiText(await res.json().catch(() => null)));
    if (parsed.ok) return { ok: true, intent: parsed.data };
    issues = parsed.issues;
    parts = [
      ...parts,
      {
        text: "Your previous reply did not match the response schema. Reply again with JSON that matches it exactly.",
      },
    ];
  }
  console.log(
    JSON.stringify({
      route: PROMPTS.refineClassify.route,
      prompt: promptTag(PROMPTS.refineClassify),
      model,
      status: 422,
      issues,
    }),
  );
  return { ok: false, status: 422, error: "ai_invalid_output" };
}

export async function handleAiRefine(c: Context<AppEnv>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  // Auth + per-user rate limit are enforced by requireUser middleware (SEC1).

  const rawBody = await c.req.json().catch(() => null);
  const parsedReq = RefineRequestSchema.safeParse(rawBody);
  if (!parsedReq.success) return c.json({ error: "invalid_request", requestId }, 400);
  if (!c.env?.GEMINI_API_KEY) return c.json({ error: "ai_unconfigured", requestId }, 503);

  const model = c.env.AI_MODEL_FAST ?? "gemini-4-hydrogen";
  const classified = await classifyWithRetry(c.env, model, parsedReq.data, meterOf(c));
  const latencyMs = Date.now() - startedAt;
  console.log(
    JSON.stringify({
      requestId,
      route: "POST /v1/ai/refine",
      model,
      status: classified.ok ? 200 : classified.status,
      latencyMs,
    }),
  );

  if (!classified.ok) {
    return c.json(
      { error: classified.error, upstream: classified.upstream, requestId },
      classified.status,
    );
  }
  return c.json(applyRefineIntent(parsedReq.data, classified.intent), 200);
}
