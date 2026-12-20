/**
 * POST /v1/ai/refine (A2/F-11): classifies free text into RefineIntent via Gemini Fast tier,
 * validates with Zod (1 retry on invalid JSON), and delegates deltas to deterministic refine-engine.
 */

import { RefineIntent, type RefineRequest, RefineRequestSchema } from "@monolith/schemas";
import type { Context } from "hono";
import { type Meter, meterOf } from "./ai-gate";
import { geminiText, parseAiOutput, structuredConfig } from "./ai-output";
import { computeDeadlineMs, geminiFetch, MIN_REPAIR_MS, remainingMs } from "./gemini";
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
  deadlineMs?: number,
): Promise<
  | { ok: true; intent: RefineIntent }
  | {
      ok: false;
      status: 502 | 503 | 504 | 422;
      error: string;
      retryAfterS?: number;
      upstream?: number;
    }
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
    if (attempt > 0 && deadlineMs !== undefined && remainingMs(deadlineMs) < MIN_REPAIR_MS) break;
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
      deadlineMs,
    );
    if (!res.ok) {
      const status =
        res.status === 504 ? 504 : res.status === 429 || res.status === 503 ? 503 : 502;
      const error =
        status === 504 ? "ai_timeout" : status === 503 ? "ai_overloaded" : "ai_upstream_error";
      const retryAfterS = status === 504 ? 5 : status === 503 ? 15 : undefined;
      return {
        ok: false,
        status,
        error,
        ...(retryAfterS ? { retryAfterS } : {}),
        upstream: res.status,
      };
    }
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

  const deadlineMs = computeDeadlineMs(c.req.header("X-Client-Timeout"), 60_000, startedAt);
  const model = c.env.AI_MODEL_FAST ?? "gemini-4-hydrogen";
  const classified = await classifyWithRetry(c.env, model, parsedReq.data, meterOf(c), deadlineMs);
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
      {
        error: classified.error,
        ...(classified.retryAfterS ? { retryAfterS: classified.retryAfterS } : {}),
        upstream: classified.upstream,
        requestId,
      },
      classified.status,
    );
  }
  return c.json(applyRefineIntent(parsedReq.data, classified.intent), 200);
}
