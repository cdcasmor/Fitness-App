/**
 * Shared Gemini REST client for Worker AI routes (docs/06_AI_SPEC.md).
 * Key lives exclusively in Worker `env.GEMINI_API_KEY`. Logs only requestId & latency.
 */
import type { z } from "zod";
import type { Meter } from "./ai-gate";
import type { Env } from "./index";

export type ModelTier = "reasoning" | "fast" | "vision";

export interface GeminiPart {
  text?: string;
  inlineData?: { mimeType: string; data: string };
}

export type GeminiResult<T> =
  | { ok: true; data: T; model: string; requestId: string; latencyMs: number }
  | {
      ok: false;
      error: "ai_unconfigured" | "ai_upstream_error" | "ai_invalid_output" | "ai_quota";
      status: 503 | 502 | 422 | 429;
      requestId: string;
      latencyMs: number;
    };

export function resolveModel(env: Env | undefined, tier: ModelTier): string {
  // D-36: hydrogen for every tier (neon is over quota, argon retired); flash is the fallback.
  if (tier === "fast") return env?.AI_MODEL_FAST ?? "gemini-4-hydrogen";
  if (tier === "vision") return env?.AI_MODEL_VISION ?? "gemini-4-hydrogen";
  return env?.AI_MODEL_REASONING ?? "gemini-4-hydrogen";
}

function buildGeminiUrl(env: Env, model: string): string {
  if (env.AI_GATEWAY_ID && env.CF_ACCOUNT_ID) {
    return `https://gateway.ai.cloudflare.com/v1/${env.CF_ACCOUNT_ID}/${env.AI_GATEWAY_ID}/google-ai-studio/v1beta/models/${model}:generateContent`;
  }
  return `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`;
}

interface GeminiApiResponse {
  candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
}

async function fetchOnce(
  env: Env,
  model: string,
  systemPrompt: string,
  parts: GeminiPart[],
  seed?: number,
  timeoutMs = GEMINI_TIMEOUT_MS,
  meter?: Meter | undefined,
): Promise<{ ok: true; text: string } | { ok: false; status: number }> {
  const body: Record<string, unknown> = {
    systemInstruction: { parts: [{ text: systemPrompt }] },
    contents: [{ role: "user", parts }],
    // No temperature: deprecated on Gemini 4 (docs/06).
    generationConfig: {
      responseMimeType: "application/json",
      ...(seed !== undefined ? { seed } : {}),
    },
  };
  const res = await geminiFetch(
    buildGeminiUrl(env, model),
    {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-goog-api-key": env.GEMINI_API_KEY ?? "",
      },
      body: JSON.stringify(body),
    },
    timeoutMs,
    meter,
  );
  if (!res.ok) return { ok: false, status: res.status };
  const payload = (await res.json().catch(() => null)) as GeminiApiResponse | null;
  const text = geminiText(payload);
  if (text.length === 0) return { ok: false, status: 502 };
  return { ok: true, text };
}

/**
 * Calls Gemini with structured JSON output, validates with Zod, retries ONCE on invalid JSON/schema,
 * and logs only requestId, route, model, status, and latencyMs.
 */
export async function callGeminiStructured<T>(options: {
  env: Env | undefined;
  route: string;
  tier: ModelTier;
  systemPrompt: string;
  parts: GeminiPart[];
  schema: z.ZodType<T>;
  seed?: number;
  extraValidate?: (parsed: T) => string | null;
  /** D-58: prices each Gemini call of this request (from meterOf(c)). */
  meter?: Meter | undefined;
}): Promise<GeminiResult<T>> {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  const model = resolveModel(options.env, options.tier);

  if (!options.env?.GEMINI_API_KEY) {
    return {
      ok: false,
      error: "ai_unconfigured",
      status: 503,
      requestId,
      latencyMs: Date.now() - startedAt,
    };
  }

  let parts = options.parts;
  for (let attempt = 0; attempt < 2; attempt++) {
    // Second attempt (repair) only while the app is still waiting (client budget, D-46).
    if (attempt > 0 && Date.now() - startedAt > REPAIR_BUDGET_MS) break;
    const timeout = options.tier === "fast" ? GEMINI_TIMEOUT_MS : GEMINI_SLOW_TIMEOUT_MS;
    const raw = await fetchOnce(
      options.env,
      model,
      options.systemPrompt,
      parts,
      options.seed,
      timeout,
      options.meter,
    );
    if (!raw.ok) {
      const latencyMs = Date.now() - startedAt;
      if (raw.status === 429) {
        // Both models out of quota: say so, so the app can tell the user instead of "unreachable".
        console.log(
          JSON.stringify({ requestId, route: options.route, model, status: 429, latencyMs }),
        );
        return { ok: false, error: "ai_quota", status: 429, requestId, latencyMs };
      }
      console.log(
        JSON.stringify({ requestId, route: options.route, model, status: 502, latencyMs }),
      );
      return { ok: false, error: "ai_upstream_error", status: 502, requestId, latencyMs };
    }

    let json: unknown = null;
    try {
      json = JSON.parse(raw.text);
    } catch {
      json = null;
    }

    const parsed = json !== null ? options.schema.safeParse(json) : null;
    const semanticErr = parsed?.success ? (options.extraValidate?.(parsed.data) ?? null) : null;
    if (parsed?.success && semanticErr === null) {
      const latencyMs = Date.now() - startedAt;
      console.log(
        JSON.stringify({ requestId, route: options.route, model, status: 200, latencyMs }),
      );
      return { ok: true, data: parsed.data, model, requestId, latencyMs };
    }

    const repairHint = semanticErr
      ? `Previous JSON violated rule: ${semanticErr}. Return ONLY valid JSON adhering strictly to the schema and catalogue.`
      : "Previous output was invalid JSON or did not match the schema. Return ONLY valid JSON.";
    parts = [...options.parts, { text: repairHint }];
  }

  const latencyMs = Date.now() - startedAt;
  console.log(JSON.stringify({ requestId, route: options.route, model, status: 422, latencyMs }));
  return { ok: false, error: "ai_invalid_output", status: 422, requestId, latencyMs };
}

/**
 * Joins every non-thought text part of the first candidate and strips ```json fences.
 * Gemini 4 can split output across parts and attach thought signatures, so parts[0] alone is unreliable.
 */
export function geminiText(payload: unknown): string {
  const parts =
    (
      payload as {
        candidates?: Array<{ content?: { parts?: Array<{ text?: string; thought?: boolean }> } }>;
      } | null
    )?.candidates?.[0]?.content?.parts ?? [];
  const joined = parts
    .filter((p) => !p.thought && typeof p.text === "string")
    .map((p) => p.text)
    .join("")
    .trim();
  return joined
    .replace(/^```(?:json)?\s*/i, "")
    .replace(/\s*```$/, "")
    .trim();
}

export const GEMINI_FALLBACK_MODEL = "gemini-3.8-flash";

/** Model id inside a generateContent URL (".../models/<id>:generateContent"). */
export function modelFromUrl(url: string): string {
  return url.match(/models\/([^:]+):/)?.[1] ?? "unknown";
}

/**
 * fetch() for generateContent that falls back once to the stable Flash tier on 429/5xx (overload).
 * D-58: when a meter is given, every answered call is priced from its usageMetadata.
 */
export async function geminiFetch(
  url: string,
  init: RequestInit,
  timeoutMs = GEMINI_TIMEOUT_MS,
  meter?: Meter | undefined,
): Promise<Response> {
  const once = async (u: string): Promise<Response> => {
    let res: Response;
    try {
      res = await fetch(u, { ...init, signal: AbortSignal.timeout(timeoutMs) });
    } catch {
      return new Response(null, { status: 504 }); // timeout / network → treated like overload
    }
    if (meter && res.ok) {
      const payload = await res
        .clone()
        .json()
        .catch(() => null);
      meter.record(modelFromUrl(u), payload, true);
    }
    return res;
  };
  const res = await once(url);
  if (res.status !== 429 && res.status < 500) return res;
  const fallback = url.replace(/models\/[^:]+:/, `models/${GEMINI_FALLBACK_MODEL}:`);
  if (fallback === url) return res;
  return once(fallback);
}

/** Upper bound per Gemini attempt so the app never waits forever (fallback gets the same budget). */
export const GEMINI_TIMEOUT_MS = 25_000;
/** Program / import / insights / vision prompts are larger; thinking models need longer. */
export const GEMINI_SLOW_TIMEOUT_MS = 35_000;
/** Skip the invalid-JSON repair retry after this long, so the whole call fits the app's 100 s wait. */
export const REPAIR_BUDGET_MS = 30_000;
