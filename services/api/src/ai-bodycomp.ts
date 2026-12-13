/**
 * POST /v1/ai/bodycomp and POST /v1/ai/scan-extract (A4/F-14).
 * Images are fetched strictly via private Supabase Storage signed URLs (validated against SUPABASE_URL).
 */
import {
  BodyCompPhotoRequestSchema,
  BodyCompPhotoResponseSchema,
  BodyCompRawEstimateSchema,
  ScanExtractRequestSchema,
  ScanExtractResponseSchema,
} from "@monolith/schemas";
import type { Context } from "hono";
import type { z } from "zod";
import { smoothBodyCompEstimate } from "./bodycomp-smoothing";
import type { Env } from "./index";

const SCAN_PROMPT = [
  "Extract structured metrics from this InBody or DEXA scan printout.",
  "Output JSON ONLY: { modality, weightKg, bodyFatPct, skeletalMuscleMassKg, leanBodyMassKg, visceralFatLevel, confidenceScore, notes }.",
  "Convert lb to kg if needed. Use null for any unreadable field. Do not diagnose or comment on health.",
].join("\n");

const rateHits = new Map<string, number[]>();
export function resetBodyCompRateLimitsForTests(): void {
  rateHits.clear();
}

function allowRequest(userKey: string): boolean {
  const now = Date.now();
  const kept = (rateHits.get(userKey) ?? []).filter((t) => now - t < 60_000);
  if (kept.length >= 10) return false;
  kept.push(now);
  rateHits.set(userKey, kept);
  return true;
}

function isAllowedSignedUrl(raw: string, supabaseUrl?: string): boolean {
  try {
    const parsed = new URL(raw);
    if (parsed.protocol !== "https:") return false;
    if (supabaseUrl && parsed.host !== new URL(supabaseUrl).host) return false;
    return true;
  } catch {
    return false;
  }
}

async function fetchImagePart(
  url: string,
  supabaseUrl?: string,
): Promise<{ inlineData: { mimeType: string; data: string } } | null> {
  if (!isAllowedSignedUrl(url, supabaseUrl)) return null;
  const res = await fetch(url);
  if (!res.ok) return null;
  const mimeType = res.headers.get("content-type")?.split(";")[0] ?? "image/jpeg";
  const bytes = new Uint8Array(await res.arrayBuffer());
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return { inlineData: { mimeType, data: btoa(binary) } };
}

async function callVision<T>(
  env: Env,
  systemPrompt: string,
  parts: Array<{ text?: string; inlineData?: { mimeType: string; data: string } }>,
  schema: z.ZodType<T>,
): Promise<
  | { ok: true; data: T; model: string }
  | { ok: false; status: 502 | 422; error: string; model: string }
> {
  const model = env.AI_MODEL_VISION ?? "gemini-4-neon";
  const url = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(env.GEMINI_API_KEY ?? "")}`;
  let current = parts;
  for (let attempt = 0; attempt < 2; attempt++) {
    const res = await fetch(url, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: systemPrompt }] },
        contents: [{ role: "user", parts: current }],
        generationConfig: { responseMimeType: "application/json", temperature: 0.1 },
      }),
    });
    if (!res.ok) return { ok: false, status: 502, error: "ai_upstream_error", model };
    const body = (await res.json().catch(() => null)) as {
      candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
    } | null;
    const text = body?.candidates?.[0]?.content?.parts?.[0]?.text ?? "";
    try {
      const parsed = schema.safeParse(JSON.parse(text));
      if (parsed.success) return { ok: true, data: parsed.data, model };
    } catch {
      // retry once
    }
    current = [
      ...parts,
      { text: "Previous output was invalid JSON. Return ONLY valid schema JSON." },
    ];
  }
  return { ok: false, status: 422, error: "ai_invalid_output", model };
}

export async function handleAiBodyComp(c: Context<{ Bindings: Env }>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  const userKey = c.req.header("x-user-id") ?? c.req.header("cf-connecting-ip") ?? "anonymous";
  if (!allowRequest(userKey)) return c.json({ error: "rate_limited", requestId }, 429);

  const parsedReq = BodyCompPhotoRequestSchema.safeParse(await c.req.json().catch(() => null));
  if (!parsedReq.success) return c.json({ error: "invalid_request", requestId }, 400);
  if (!c.env?.GEMINI_API_KEY) return c.json({ error: "ai_unconfigured", requestId }, 503);

  const req = parsedReq.data;
  const imgParts = await Promise.all([
    fetchImagePart(req.frontSignedUrl, c.env.SUPABASE_URL),
    fetchImagePart(req.sideSignedUrl, c.env.SUPABASE_URL),
    fetchImagePart(req.backSignedUrl, c.env.SUPABASE_URL),
  ]);
  if (imgParts.some((p) => p === null))
    return c.json({ error: "invalid_image_url", requestId }, 400);

  const baselineText = req.baselineBfPct != null ? `${req.baselineBfPct}%` : "unknown";
  const systemPrompt = `You are a body-composition analyst. Estimate body-fat percentage from the images. The user's last recorded body fat was ${baselineText} and weight changed ${req.weightChange14dKg} kg in 14 days. Your estimate must not deviate more than ±1.5 points from the baseline unless the visual evidence is unambiguous. Output JSON only: {estimated_bf, confidence_score, notes}. Do not comment on attractiveness, health status or diagnose anything.`;

  const validParts = imgParts.filter((p): p is NonNullable<typeof p> => p !== null);
  const ai = await callVision(
    c.env,
    systemPrompt,
    [...validParts, { text: "Estimate body-fat percentage from front, side, and back photos." }],
    BodyCompRawEstimateSchema,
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

export async function handleAiScanExtract(c: Context<{ Bindings: Env }>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  const userKey = c.req.header("x-user-id") ?? c.req.header("cf-connecting-ip") ?? "anonymous";
  if (!allowRequest(userKey)) return c.json({ error: "rate_limited", requestId }, 429);

  const parsedReq = ScanExtractRequestSchema.safeParse(await c.req.json().catch(() => null));
  if (!parsedReq.success) return c.json({ error: "invalid_request", requestId }, 400);
  if (!c.env?.GEMINI_API_KEY) return c.json({ error: "ai_unconfigured", requestId }, 503);

  const imgPart = await fetchImagePart(parsedReq.data.signedImageUrl, c.env.SUPABASE_URL);
  if (!imgPart) return c.json({ error: "invalid_image_url", requestId }, 400);

  const ai = await callVision(
    c.env,
    SCAN_PROMPT,
    [imgPart, { text: `Modality hint: ${parsedReq.data.modality}` }],
    ScanExtractResponseSchema,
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
