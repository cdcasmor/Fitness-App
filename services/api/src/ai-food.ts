/**
 * POST /v1/ai/food (A3/F-13): analyzes meal text or private Supabase Storage signed image URL,
 * returns structured items + macro totals + confidence. User always edits & confirms on iOS.
 */

import { FoodAnalyzeRequestSchema, type FoodAnalyzeResponse } from "@monolith/schemas";
import type { Context } from "hono";
import { meterOf } from "./ai-gate";
import { geminiText, parseAiOutput, structuredConfig } from "./ai-output";
import { computeDeadlineMs, geminiFetch, MIN_REPAIR_MS, remainingMs } from "./gemini";
import type { AppEnv } from "./index";
import { fetchPrivateImage } from "./private-image";
import { PROMPTS, promptTag } from "./prompts";

function normalizeTotals(data: FoodAnalyzeResponse): FoodAnalyzeResponse {
  const kcal = data.items.reduce((sum, i) => sum + i.kcal, 0);
  const protein = Math.round(data.items.reduce((sum, i) => sum + i.protein, 0) * 10) / 10;
  const carbs = Math.round(data.items.reduce((sum, i) => sum + i.carbs, 0) * 10) / 10;
  const fat = Math.round(data.items.reduce((sum, i) => sum + i.fat, 0) * 10) / 10;
  return { ...data, kcal, protein, carbs, fat };
}

export async function handleAiFood(c: Context<AppEnv>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  // Auth + per-user rate limit are enforced by requireUser middleware (SEC1).

  const rawBody = await c.req.json().catch(() => null);
  const parsedReq = FoodAnalyzeRequestSchema.safeParse(rawBody);
  if (!parsedReq.success) return c.json({ error: "invalid_request", requestId }, 400);
  if (!c.env?.GEMINI_API_KEY) return c.json({ error: "ai_unconfigured", requestId }, 503);

  const req = parsedReq.data;
  const parts: Array<{ text?: string; inlineData?: { mimeType: string; data: string } }> = [];

  if (req.signedImageUrl) {
    const img = await fetchPrivateImage(req.signedImageUrl, c.env.SUPABASE_URL, c.get("userId"));
    if (!img.ok) return c.json({ error: img.error, requestId }, 400);
    parts.push(img.part);
  }

  parts.push({
    text: `MEAL_INPUT:\n${JSON.stringify({ text: req.text ?? "", units: req.units })}`,
  });

  // W1.5 (D-58): typed meals go to Flash Lite, measured 17 Dec at 4.7% mean kcal error vs Hydrogen's
  // 3.1%, 7× faster and ~15× cheaper. Photos stay on Hydrogen until a photo comparison is run.
  const model = req.signedImageUrl
    ? (c.env.AI_MODEL_VISION ?? "gemini-4-hydrogen")
    : (c.env.AI_MODEL_FOOD ?? "gemini-3.5-flash-lite");
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;

  const deadlineMs = computeDeadlineMs(c.req.header("X-Client-Timeout"), 60_000, startedAt);
  const prompt = PROMPTS.foodEstimate;
  let issues: string[] = [];
  let currentParts = parts;
  for (let attempt = 0; attempt < 2; attempt++) {
    if (attempt > 0 && remainingMs(deadlineMs) < MIN_REPAIR_MS) break;
    const res = await geminiFetch(
      url,
      {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "x-goog-api-key": c.env.GEMINI_API_KEY,
        },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: prompt.system }] },
          contents: [{ role: "user", parts: currentParts }],
          generationConfig: structuredConfig(prompt.output),
        }),
      },
      undefined,
      meterOf(c),
      deadlineMs,
    );
    const log = (status: number, extra: Record<string, unknown> = {}) =>
      console.log(
        JSON.stringify({
          requestId,
          route: prompt.route,
          prompt: promptTag(prompt),
          model,
          status,
          latencyMs: Date.now() - startedAt,
          photo: Boolean(req.signedImageUrl),
          attempt,
          ...extra,
        }),
      );
    if (!res.ok) {
      const status =
        res.status === 504 ? 504 : res.status === 429 || res.status === 503 ? 503 : 502;
      const error =
        status === 504 ? "ai_timeout" : status === 503 ? "ai_overloaded" : "ai_upstream_error";
      const retryAfterS = status === 504 ? 5 : status === 503 ? 15 : undefined;
      log(status, { upstream: res.status, outcome: error });
      return c.json({ error, ...(retryAfterS ? { retryAfterS } : {}), requestId }, status);
    }
    const parsed = parseAiOutput(prompt.output, geminiText(await res.json().catch(() => null)));
    if (parsed.ok) {
      log(200, { repaired: parsed.repaired });
      return c.json(normalizeTotals(parsed.data), 200);
    }
    issues = parsed.issues;
    currentParts = [
      ...parts,
      {
        text: "Your previous reply did not match the response schema. Reply again with JSON that matches it exactly.",
      },
    ];
  }
  console.log(
    JSON.stringify({
      requestId,
      route: prompt.route,
      prompt: promptTag(prompt),
      model,
      status: 422,
      latencyMs: Date.now() - startedAt,
      photo: Boolean(req.signedImageUrl),
      issues,
    }),
  );
  return c.json({ error: "ai_invalid_output", requestId }, 422);
}
