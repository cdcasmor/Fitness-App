/**
 * Shared Gemini REST client for Worker AI routes (docs/06_AI_SPEC.md).
 * M2: single request deadline from `X-Client-Timeout` (clientBudget - 5 s) so the Worker
 * always replies with 503/504 + retryAfterS before iOS times out.
 */
import type { Meter } from "./ai-gate";
import { geminiText, parseAiOutput, structuredConfig } from "./ai-output";
import type { Env } from "./index";
import { type PromptSpec, promptTag, renderPrompt } from "./prompts";

export { geminiText } from "./ai-output";

export type ModelTier = "reasoning" | "fast" | "vision";

export interface GeminiPart {
  text?: string;
  inlineData?: { mimeType: string; data: string };
}

export type GeminiResult<T> =
  | { ok: true; data: T; model: string; requestId: string; latencyMs: number }
  | {
      ok: false;
      error:
        | "ai_unconfigured"
        | "ai_upstream_error"
        | "ai_invalid_output"
        | "ai_overloaded"
        | "ai_timeout";
      status: 503 | 502 | 422 | 504;
      retryAfterS?: number;
      requestId: string;
      latencyMs: number;
    };

export const GEMINI_FALLBACK_MODEL = "gemini-3.8-flash";
export const GEMINI_TIMEOUT_MS = 25_000;
export const GEMINI_SLOW_TIMEOUT_MS = 35_000;
export const REPAIR_BUDGET_MS = 30_000;
export const CLIENT_SAFETY_MARGIN_MS = 5_000;
export const MIN_ATTEMPT_MS = 2_000;
export const MIN_FALLBACK_MS = 4_000;
export const MIN_REPAIR_MS = 6_000;

/** Computes a single request deadline = startedAt + clamp(clientBudget, 10s..120s) - 5s. */
export function computeDeadlineMs(
  clientTimeoutHeader: string | undefined,
  defaultBudgetMs = 60_000,
  startedAt = Date.now(),
): number {
  const parsedSec = clientTimeoutHeader ? Number(clientTimeoutHeader) : Number.NaN;
  const rawBudget =
    Number.isFinite(parsedSec) && parsedSec > 0 ? parsedSec * 1000 : defaultBudgetMs;
  const clamped = Math.min(120_000, Math.max(10_000, rawBudget));
  return startedAt + Math.max(MIN_ATTEMPT_MS, clamped - CLIENT_SAFETY_MARGIN_MS);
}

export function remainingMs(deadlineMs: number, now = Date.now()): number {
  return Math.max(0, deadlineMs - now);
}

export function effectiveTimeoutMs(
  desiredMs: number,
  deadlineMs?: number,
  now = Date.now(),
): number {
  if (deadlineMs === undefined) return desiredMs;
  return Math.min(desiredMs, remainingMs(deadlineMs, now));
}

export function resolveModel(env: Env | undefined, tier: ModelTier): string {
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
  responseSchema: Parameters<typeof structuredConfig>[0],
  seed?: number,
  timeoutMs = GEMINI_TIMEOUT_MS,
  meter?: Meter | undefined,
  deadlineMs?: number,
): Promise<{ ok: true; text: string } | { ok: false; status: number }> {
  const body: Record<string, unknown> = {
    systemInstruction: { parts: [{ text: systemPrompt }] },
    contents: [{ role: "user", parts }],
    generationConfig: structuredConfig(responseSchema, seed),
  };
  const res = await geminiFetch(
    buildGeminiUrl(env, model),
    {
      method: "POST",
      headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY ?? "" },
      body: JSON.stringify(body),
    },
    timeoutMs,
    meter,
    deadlineMs,
  );
  if (!res.ok) return { ok: false, status: res.status };
  const payload = (await res.json().catch(() => null)) as GeminiApiResponse | null;
  const text = geminiText(payload);
  return text.length > 0 ? { ok: true, text } : { ok: false, status: 502 };
}

export async function callGeminiStructured<T>(options: {
  env: Env | undefined;
  route: string;
  tier: ModelTier;
  prompt: PromptSpec<T>;
  promptVars?: Record<string, string | number>;
  parts: GeminiPart[];
  seed?: number;
  extraValidate?: (parsed: T) => string | null;
  meter?: Meter | undefined;
  clientTimeoutHeader?: string | undefined;
  defaultBudgetMs?: number;
}): Promise<GeminiResult<T>> {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  const defaultBudget = options.defaultBudgetMs ?? (options.tier === "fast" ? 60_000 : 100_000);
  const deadlineMs = computeDeadlineMs(options.clientTimeoutHeader, defaultBudget, startedAt);
  const model = resolveModel(options.env, options.tier);
  const prompt = promptTag(options.prompt);
  const systemPrompt = renderPrompt(options.prompt, options.promptVars);
  let issues: string[] = [];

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
    if (
      attempt > 0 &&
      (Date.now() - startedAt > REPAIR_BUDGET_MS || remainingMs(deadlineMs) < MIN_REPAIR_MS)
    )
      break;
    const desired = options.tier === "fast" ? GEMINI_TIMEOUT_MS : GEMINI_SLOW_TIMEOUT_MS;
    const raw = await fetchOnce(
      options.env,
      model,
      systemPrompt,
      parts,
      options.prompt.output,
      options.seed,
      desired,
      options.meter,
      deadlineMs,
    );
    if (!raw.ok) {
      const latencyMs = Date.now() - startedAt;
      const isTimeout = raw.status === 504;
      const isOverload = raw.status === 429 || raw.status === 503;
      const status = isTimeout ? 504 : isOverload ? 503 : 502;
      const error = isTimeout ? "ai_timeout" : isOverload ? "ai_overloaded" : "ai_upstream_error";
      const retryAfterS = isTimeout ? 5 : isOverload ? 15 : undefined;
      console.log(
        JSON.stringify({
          requestId,
          route: options.route,
          prompt,
          model,
          status,
          latencyMs,
          attempt,
          outcome: error,
        }),
      );
      return {
        ok: false,
        error,
        status,
        ...(retryAfterS ? { retryAfterS } : {}),
        requestId,
        latencyMs,
      };
    }

    const parsed = parseAiOutput(options.prompt.output, raw.text);
    const semanticErr = parsed.ok ? (options.extraValidate?.(parsed.data) ?? null) : null;
    if (parsed.ok && semanticErr === null) {
      const latencyMs = Date.now() - startedAt;
      console.log(
        JSON.stringify({
          requestId,
          route: options.route,
          prompt,
          model,
          status: 200,
          latencyMs,
          repaired: parsed.repaired,
          attempt,
          outcome: "ok",
        }),
      );
      return { ok: true, data: parsed.data, model, requestId, latencyMs };
    }
    issues = parsed.ok ? ["extra_validate"] : parsed.issues;
    const repairHint = semanticErr
      ? `Previous JSON violated rule: ${semanticErr}. Return ONLY valid JSON adhering strictly to the schema and catalogue.`
      : "Previous output was invalid JSON or did not match the schema. Return ONLY valid JSON.";
    parts = [...options.parts, { text: repairHint }];
  }

  const latencyMs = Date.now() - startedAt;
  console.log(
    JSON.stringify({
      requestId,
      route: options.route,
      prompt,
      model,
      status: 422,
      latencyMs,
      issues,
      outcome: "ai_invalid_output",
    }),
  );
  return { ok: false, error: "ai_invalid_output", status: 422, requestId, latencyMs };
}

export function modelFromUrl(url: string): string {
  return url.match(/models\/([^:]+):/)?.[1] ?? "unknown";
}

export async function geminiFetch(
  url: string,
  init: RequestInit,
  timeoutMs = GEMINI_TIMEOUT_MS,
  meter?: Meter | undefined,
  deadlineMs?: number,
): Promise<Response> {
  const once = async (u: string): Promise<Response> => {
    const budget = effectiveTimeoutMs(timeoutMs, deadlineMs);
    if (budget < MIN_ATTEMPT_MS) return new Response(null, { status: 504 });
    let res: Response;
    try {
      res = await fetch(u, { ...init, signal: AbortSignal.timeout(budget) });
    } catch {
      return new Response(null, { status: 504 });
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
  if (deadlineMs !== undefined && remainingMs(deadlineMs) < MIN_FALLBACK_MS) {
    return res.status === 429
      ? new Response(null, { status: 503 })
      : new Response(null, { status: 504 });
  }
  const fallback = url.replace(/models\/[^:]+:/, `models/${GEMINI_FALLBACK_MODEL}:`);
  if (fallback === url) return res;
  return once(fallback);
}
