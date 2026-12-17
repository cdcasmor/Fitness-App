/**
 * D-58: the budget gate in front of every /v1/ai/* route, and the meter that prices each Gemini call.
 * Before: one RPC (ai_budget_state) → decide(). After: one insert per Gemini call into ai_calls.
 * Fails closed when the server isn't configured, except in local/test runs.
 */
import type { Context, MiddlewareHandler } from "hono";
import type { AppEnv, Env } from "./index";
import {
  BUDGETS,
  type BudgetState,
  costUsd,
  decide,
  FEATURE_BY_ROUTE,
  type Feature,
  parseUsage,
  resolveTier,
  startOfNextDayUtc,
  startOfNextMonthUtc,
  type Tier,
} from "./metering";

export interface MeterEntry {
  model: string;
  inputTokens: number;
  outputTokens: number;
  costUsd: number;
  status: "ok" | "error";
}

/** Collects the Gemini calls of one request. Keyed by the Request so concurrent requests never mix. */
export class Meter {
  readonly entries: MeterEntry[] = [];
  record(model: string, payload: unknown, ok: boolean): void {
    const usage = parseUsage(payload);
    this.entries.push({
      model,
      ...usage,
      costUsd: costUsd(model, usage),
      status: ok ? "ok" : "error",
    });
  }
}

const meters = new WeakMap<Request, Meter>();
export function meterOf(c: Context): Meter | undefined {
  return meters.get(c.req.raw);
}

export const DEFAULT_GLOBAL_CEILING_USD = 15;

type GateEnv = Env;

function serviceHeaders(env: GateEnv): Record<string, string> {
  const key = env.SUPABASE_SERVICE_ROLE_KEY ?? "";
  return { apikey: key, Authorization: `Bearer ${key}`, "content-type": "application/json" };
}

export function defaultTier(env: GateEnv | undefined): Tier {
  const t = env?.DEFAULT_TIER;
  return t === "premium" || t === "tester" ? t : "free";
}

export function toBudgetState(raw: Record<string, unknown> | null): BudgetState {
  const num = (k: string) => Number(raw?.[k] ?? 0) || 0;
  const g = raw?.grant_tier;
  return {
    grantTier: g === "tester" || g === "premium" ? g : null,
    subscriptionActive: raw?.subscription_active === true,
    monthUsd: num("month_usd"),
    dayUsd: num("day_usd"),
    globalDayUsd: num("global_day_usd"),
    food7d: num("food_7d"),
    programEver: num("program_ever"),
  };
}

export async function loadBudgetState(env: GateEnv, userId: string): Promise<BudgetState | null> {
  const res = await fetch(`${env.SUPABASE_URL}/rest/v1/rpc/ai_budget_state`, {
    method: "POST",
    headers: serviceHeaders(env),
    body: JSON.stringify({ p_user: userId }),
  }).catch(() => null);
  if (!res?.ok) return null;
  return toBudgetState((await res.json().catch(() => null)) as Record<string, unknown> | null);
}

async function recordCalls(
  env: GateEnv,
  userId: string,
  feature: Feature,
  meter: Meter,
  latencyMs: number,
) {
  if (meter.entries.length === 0) return;
  const rows = meter.entries.map((e) => ({
    user_id: userId,
    feature,
    model: e.model,
    input_tokens: e.inputTokens,
    output_tokens: e.outputTokens,
    cost_usd: Number(e.costUsd.toFixed(6)),
    latency_ms: latencyMs,
    status: e.status,
  }));
  await fetch(`${env.SUPABASE_URL}/rest/v1/ai_calls`, {
    method: "POST",
    headers: { ...serviceHeaders(env), Prefer: "return=minimal" },
    body: JSON.stringify(rows),
  }).catch(() => null);
  // Cost line for logs and alerts (no user id, no content).
  const total = rows.reduce((s, r) => s + r.cost_usd, 0);
  console.log(JSON.stringify({ metric: "ai_cost", feature, calls: rows.length, usd: total }));
}

/** Production refuses AI calls it can't meter; elsewhere they run unmetered with a warning. */
const failsClosed = (env: GateEnv | undefined) => env?.ENVIRONMENT === "production";

/** Runs after requireUser, which sets the verified user id. */
export const aiGate: MiddlewareHandler<AppEnv> = async (c, next) => {
  const feature = FEATURE_BY_ROUTE[c.req.path];
  const userId = c.get("userId");
  if (!feature || !userId) return next();
  const configured = Boolean(c.env?.SUPABASE_URL && c.env?.SUPABASE_SERVICE_ROLE_KEY);
  if (!configured) {
    if (failsClosed(c.env)) return c.json({ error: "metering_not_configured" }, 503);
    console.log(
      JSON.stringify({ warn: "metering_not_configured", env: c.env?.ENVIRONMENT ?? "unknown" }),
    );
    return next();
  }
  const state = await loadBudgetState(c.env, userId);
  if (!state) return c.json({ error: "metering_unavailable" }, 503);
  const ceiling =
    Number(c.env.AI_DAILY_CEILING_USD ?? DEFAULT_GLOBAL_CEILING_USD) || DEFAULT_GLOBAL_CEILING_USD;
  const verdict = decide(feature, state, {
    defaultTier: defaultTier(c.env),
    globalCeilingUsd: ceiling,
    now: new Date(),
  });
  if (!verdict.ok) {
    if (verdict.error === "ai_paused")
      console.log(JSON.stringify({ alert: "ai_daily_ceiling_reached", ceiling }));
    return c.json(
      {
        error: verdict.error,
        tier: verdict.tier,
        scope: verdict.scope,
        resetsAt: verdict.resetsAt,
      },
      verdict.status,
    );
  }
  const meter = new Meter();
  meters.set(c.req.raw, meter);
  const started = Date.now();
  await next();
  const work = recordCalls(c.env, userId, feature, meter, Date.now() - started);
  try {
    c.executionCtx.waitUntil(work);
  } catch {
    await work; // no execution context (tests)
  }
};

/** GET /v1/me/entitlements: tier, budget and what's left, for the app's paywall and allowance screens. */
export async function handleEntitlements(c: Context<AppEnv>) {
  const userId = c.get("userId");
  const configured = Boolean(c.env?.SUPABASE_URL && c.env?.SUPABASE_SERVICE_ROLE_KEY);
  const state = configured ? await loadBudgetState(c.env, userId) : null;
  if (configured && !state) return c.json({ error: "metering_unavailable" }, 503);
  const tier = state ? resolveTier(state, defaultTier(c.env)) : defaultTier(c.env);
  const budget = BUDGETS[tier];
  const now = new Date();
  return c.json({
    tier,
    premium: tier !== "free",
    budget: {
      monthUsd: budget.monthUsd,
      dayUsd: budget.dayUsd,
      spentMonthUsd: state?.monthUsd ?? 0,
      spentDayUsd: state?.dayUsd ?? 0,
      monthResetsAt: startOfNextMonthUtc(now),
      dayResetsAt: startOfNextDayUtc(now),
    },
    free:
      tier === "free"
        ? { foodUsedLast7Days: state?.food7d ?? 0, programUsed: (state?.programEver ?? 0) > 0 }
        : null,
  });
}
