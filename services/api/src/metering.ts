/**
 * D-58 AI cost control: pure pricing, tiers and budget decisions (plan W1, W2.1).
 * Every AI call is priced from Gemini's own token counts and checked against the user's tier budget
 * before it runs. No I/O here; ai-gate.ts does the reads and writes.
 */

export type Tier = "free" | "premium" | "tester";
export type Feature = "program" | "import" | "refine" | "food" | "bodycomp" | "scan" | "insights";

/** USD per 1M tokens. Output includes thinking tokens. Longest matching prefix wins. */
export const MODEL_PRICES: Record<string, { input: number; output: number }> = {
  "gemini-4-hydrogen": { input: 1.5, output: 7.5 },
  "gemini-4-neon": { input: 3.0, output: 15.0 },
  // Intro $0.75/$3.75 ends 31 Dec 2026; priced at the standard rate so budgets never undercount.
  "gemini-3.8-flash": { input: 1.5, output: 7.5 },
  "gemini-3.5-flash-lite": { input: 0.3, output: 2.5 },
};
/** Unknown models are priced as the most expensive one we use, so a new model can't slip past a budget. */
const UNKNOWN_PRICE = { input: 3.0, output: 15.0 };

export function priceFor(model: string): { input: number; output: number } {
  const key = Object.keys(MODEL_PRICES)
    .filter((k) => model.startsWith(k))
    .sort((a, b) => b.length - a.length)[0];
  return (key && MODEL_PRICES[key]) || UNKNOWN_PRICE;
}

export interface Usage {
  inputTokens: number;
  outputTokens: number;
}

/** Reads `usageMetadata` from a generateContent response; thoughts count as output. */
export function parseUsage(payload: unknown): Usage {
  const u = (payload as { usageMetadata?: Record<string, unknown> } | null)?.usageMetadata ?? {};
  const n = (k: string) =>
    typeof u[k] === "number" && Number.isFinite(u[k]) ? (u[k] as number) : 0;
  return {
    inputTokens: n("promptTokenCount"),
    outputTokens: n("candidatesTokenCount") + n("thoughtsTokenCount"),
  };
}

export function costUsd(model: string, usage: Usage): number {
  const p = priceFor(model);
  return (usage.inputTokens * p.input + usage.outputTokens * p.output) / 1_000_000;
}

export const BUDGETS: Record<Tier, { monthUsd: number; dayUsd: number }> = {
  free: { monthUsd: 0.2, dayUsd: 0.05 },
  premium: { monthUsd: 2.0, dayUsd: 0.25 },
  tester: { monthUsd: 5.0, dayUsd: 1.0 },
};

/** Free allowances by count (product rule), on top of the dollar budget. */
export const FREE_FOOD_PER_7_DAYS = 3;
export const FREE_PROGRAMS_EVER = 1;
const FREE_FEATURES: ReadonlySet<Feature> = new Set(["program", "food"]);

export const FEATURE_BY_ROUTE: Record<string, Feature> = {
  "/v1/ai/program": "program",
  "/v1/ai/program-import": "import",
  "/v1/ai/refine": "refine",
  "/v1/ai/food": "food",
  "/v1/ai/bodycomp": "bodycomp",
  "/v1/ai/scan-extract": "scan",
  "/v1/ai/insights": "insights",
};

/** What the database knows about a user's spend and entitlements (ai_budget_state). */
export interface BudgetState {
  grantTier: "premium" | "tester" | null;
  subscriptionActive: boolean;
  monthUsd: number;
  dayUsd: number;
  globalDayUsd: number;
  food7d: number;
  programEver: number;
}

/** Tester grant beats a subscription, which beats the default (free; staging uses tester). */
export function resolveTier(state: BudgetState, defaultTier: Tier = "free"): Tier {
  if (state.grantTier === "tester") return "tester";
  if (state.grantTier === "premium" || state.subscriptionActive) return "premium";
  return defaultTier;
}

export type Decision =
  | { ok: true; tier: Tier }
  | {
      ok: false;
      tier: Tier;
      status: 402 | 429 | 503;
      error: "premium_required" | "ai_allowance" | "ai_budget" | "ai_paused";
      scope?: "day" | "month" | "week" | "ever";
      resetsAt?: string;
    };

export function startOfNextMonthUtc(now: Date): string {
  return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() + 1, 1)).toISOString();
}

export function startOfNextDayUtc(now: Date): string {
  return new Date(
    Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1),
  ).toISOString();
}

/** Runs before every AI call. Order: global ceiling, tier access, free counts, month, then day. */
export function decide(
  feature: Feature,
  state: BudgetState,
  opts: { defaultTier?: Tier; globalCeilingUsd: number; now: Date },
): Decision {
  const tier = resolveTier(state, opts.defaultTier);
  if (state.globalDayUsd >= opts.globalCeilingUsd) {
    return {
      ok: false,
      tier,
      status: 503,
      error: "ai_paused",
      resetsAt: startOfNextDayUtc(opts.now),
    };
  }
  if (tier === "free") {
    if (!FREE_FEATURES.has(feature))
      return { ok: false, tier, status: 402, error: "premium_required" };
    if (feature === "food" && state.food7d >= FREE_FOOD_PER_7_DAYS) {
      return { ok: false, tier, status: 402, error: "ai_allowance", scope: "week" };
    }
    if (feature === "program" && state.programEver >= FREE_PROGRAMS_EVER) {
      return { ok: false, tier, status: 402, error: "ai_allowance", scope: "ever" };
    }
  }
  const budget = BUDGETS[tier];
  if (state.monthUsd >= budget.monthUsd) {
    return {
      ok: false,
      tier,
      status: 429,
      error: "ai_budget",
      scope: "month",
      resetsAt: startOfNextMonthUtc(opts.now),
    };
  }
  if (state.dayUsd >= budget.dayUsd) {
    return {
      ok: false,
      tier,
      status: 429,
      error: "ai_budget",
      scope: "day",
      resetsAt: startOfNextDayUtc(opts.now),
    };
  }
  return { ok: true, tier };
}
