/**
 * POST /v1/ai/bodycomp and POST /v1/ai/scan-extract (A4/F-14).
 * Images are fetched only from the caller's own folder in private Supabase Storage (private-image.ts).
 */

import {
  BodyCompPhotoRequestSchema,
  BodyCompPhotoResponseSchema,
  ScanExtractRequestSchema,
} from "@monolith/schemas";
import type { Context } from "hono";
import { type Meter, meterOf } from "./ai-gate";
import { geminiText, parseAiOutput, structuredConfig } from "./ai-output";
import { smoothBodyCompEstimate } from "./bodycomp-smoothing";
import { geminiFetch } from "./gemini";
import type { AppEnv, Env } from "./index";
import { fetchPrivateImage } from "./private-image";
import { PROMPTS, type PromptSpec, promptTag, renderPrompt } from "./prompts";

async function callVision<T>(
  env: Env,
  prompt: PromptSpec<T>,
  parts: Array<{ text?: string; inlineData?: { mimeType: string; data: string } }>,
  meter?: Meter | undefined,
  vars: Record<string, string | number> = {},
): Promise<
  | { ok: true; data: T; model: string }
  | { ok: false; status: 502 | 422; error: string; model: string }
> {
  const model = env.AI_MODEL_VISION ?? "gemini-4-hydrogen";
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;
  let current = parts;
  let issues: string[] = [];
  for (let attempt = 0; attempt < 2; attempt++) {
    const res = await geminiFetch(
      url,
      {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "x-goog-api-key": env.GEMINI_API_KEY ?? "",
        },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: renderPrompt(prompt, vars) }] },
          contents: [{ role: "user", parts: current }],
          generationConfig: structuredConfig(prompt.output),
        }),
      },
      undefined,
      meter,
    );
    if (!res.ok) return { ok: false, status: 502, error: "ai_upstream_error", model };
    const parsed = parseAiOutput(prompt.output, geminiText(await res.json().catch(() => null)));
    if (parsed.ok) return { ok: true, data: parsed.data, model };
    issues = parsed.issues;
    current = [
      ...parts,
      {
        text: "Your previous reply did not match the response schema. Reply again with JSON that matches it exactly.",
      },
    ];
  }
  console.log(
    JSON.stringify({ route: prompt.route, prompt: promptTag(prompt), model, status: 422, issues }),
  );
  return { ok: false, status: 422, error: "ai_invalid_output", model };
}

export async function handleAiBodyComp(c: Context<AppEnv>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  // Auth + per-user rate limit are enforced by requireUser middleware (SEC1).

  const parsedReq = BodyCompPhotoRequestSchema.safeParse(await c.req.json().catch(() => null));
  if (!parsedReq.success) return c.json({ error: "invalid_request", requestId }, 400);
  if (!c.env?.GEMINI_API_KEY) return c.json({ error: "ai_unconfigured", requestId }, 503);

  const req = parsedReq.data;
  const userId = c.get("userId");
  const images = await Promise.all(
    [req.frontSignedUrl, req.sideSignedUrl, req.backSignedUrl].map((u) =>
      fetchPrivateImage(u, c.env.SUPABASE_URL, userId),
    ),
  );
  const failed = images.find((i) => !i.ok);
  if (failed && !failed.ok) return c.json({ error: failed.error, requestId }, 400);
  const imgParts = images.flatMap((i) => (i.ok ? [i.part] : []));

  const baselineText = req.baselineBfPct != null ? `${req.baselineBfPct}%` : "unknown";

  const ai = await callVision(
    c.env,
    PROMPTS.bodyCompPhoto,
    [...imgParts, { text: "Estimate body-fat percentage from front, side, and back photos." }],
    meterOf(c),
    { baseline: baselineText, weightChange: req.weightChange14dKg },
  );
  console.log(
    JSON.stringify({
      requestId,
      route: "POST /v1/ai/bodycomp",
      model: ai.model,
      status: ai.ok ? 200 : ai.status,
      latencyMs: Date.now() - startedAt,
    }),
  );
  if (!ai.ok) return c.json({ error: ai.error, requestId }, ai.status);

  const smoothed = smoothBodyCompEstimate({
    rawBfPct: ai.data.estimated_bf,
    baselineBfPct: req.baselineBfPct ?? null,
    history: req.history,
  });
  return c.json(
    BodyCompPhotoResponseSchema.parse({
      ...smoothed,
      confidenceScore: ai.data.confidence_score,
      notes: ai.data.notes,
    }),
    200,
  );
}

export async function handleAiScanExtract(c: Context<AppEnv>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  // Auth + per-user rate limit are enforced by requireUser middleware (SEC1).

  const parsedReq = ScanExtractRequestSchema.safeParse(await c.req.json().catch(() => null));
  if (!parsedReq.success) return c.json({ error: "invalid_request", requestId }, 400);
  if (!c.env?.GEMINI_API_KEY) return c.json({ error: "ai_unconfigured", requestId }, 503);

  const img = await fetchPrivateImage(
    parsedReq.data.signedImageUrl,
    c.env.SUPABASE_URL,
    c.get("userId"),
  );
  if (!img.ok) return c.json({ error: img.error, requestId }, 400);
  const imgPart = img.part;

  const ai = await callVision(
    c.env,
    PROMPTS.scanExtract,
    [imgPart, { text: `Modality hint: ${parsedReq.data.modality}` }],
    meterOf(c),
  );
  console.log(
    JSON.stringify({
      requestId,
      route: "POST /v1/ai/scan-extract",
      model: ai.model,
      status: ai.ok ? 200 : ai.status,
      latencyMs: Date.now() - startedAt,
    }),
  );
  if (!ai.ok) return c.json({ error: ai.error, requestId }, ai.status);
  return c.json(ai.data, 200);
}
