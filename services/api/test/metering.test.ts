import { afterEach, describe, expect, it, vi } from "vitest";
import app from "../src/index";
import {
  type BudgetState,
  costUsd,
  decide,
  parseUsage,
  priceFor,
  resolveTier,
} from "../src/metering";

const now = new Date("2027-01-15T12:00:00Z");
const base: BudgetState = {
  grantTier: null,
  subscriptionActive: false,
  monthUsd: 0,
  dayUsd: 0,
  globalDayUsd: 0,
  food7d: 0,
  programEver: 0,
};
const opts = { globalCeilingUsd: 15, now };

describe("D-58 pricing", () => {
  it("prices tokens from usageMetadata, thoughts as output", () => {
    const usage = parseUsage({
      usageMetadata: {
        promptTokenCount: 1000,
        candidatesTokenCount: 500,
        thoughtsTokenCount: 1500,
      },
    });
    expect(usage).toEqual({ inputTokens: 1000, outputTokens: 2000 });
    // 1000 × $1.50 + 2000 × $7.50 per 1M = $0.0165
    expect(costUsd("gemini-4-hydrogen", usage)).toBeCloseTo(0.0165, 6);
    expect(parseUsage(null)).toEqual({ inputTokens: 0, outputTokens: 0 });
  });

  it("prices unknown models at the most expensive rate", () => {
    expect(priceFor("gemini-9-mystery")).toEqual({ input: 3, output: 15 });
    expect(priceFor("gemini-3.5-flash-lite-preview")).toEqual({ input: 0.3, output: 2.5 });
  });
});

describe("D-58 tiers and budgets", () => {
  it("tester grant beats subscription beats default", () => {
    expect(resolveTier(base)).toBe("free");
    expect(resolveTier(base, "tester")).toBe("tester");
    expect(resolveTier({ ...base, subscriptionActive: true })).toBe("premium");
    expect(resolveTier({ ...base, subscriptionActive: true, grantTier: "tester" })).toBe("tester");
  });

  it("free users get 1 AI program, 3 food logs a week, nothing else", () => {
    expect(decide("food", base, opts)).toEqual({ ok: true, tier: "free" });
    expect(decide("food", { ...base, food7d: 3 }, opts)).toMatchObject({
      ok: false,
      status: 402,
      error: "ai_allowance",
      scope: "week",
    });
    expect(decide("program", { ...base, programEver: 1 }, opts)).toMatchObject({
      ok: false,
      error: "ai_allowance",
      scope: "ever",
    });
    expect(decide("refine", base, opts)).toMatchObject({
      ok: false,
      status: 402,
      error: "premium_required",
    });
  });

  it("Premium stops at $2 a month and $0.25 a day", () => {
    const p = { ...base, subscriptionActive: true };
    expect(decide("refine", { ...p, monthUsd: 1.99, dayUsd: 0.1 }, opts).ok).toBe(true);
    expect(decide("refine", { ...p, monthUsd: 2.0 }, opts)).toMatchObject({
      ok: false,
      status: 429,
      error: "ai_budget",
      scope: "month",
      resetsAt: "2027-02-01T00:00:00.000Z",
    });
    expect(decide("food", { ...p, dayUsd: 0.25 }, opts)).toMatchObject({
      error: "ai_budget",
      scope: "day",
      resetsAt: "2027-01-16T00:00:00.000Z",
    });
  });

  it("testers get $5 a month; the global ceiling pauses everyone", () => {
    const t = { ...base, grantTier: "tester" as const };
    expect(decide("bodycomp", { ...t, monthUsd: 4.9, dayUsd: 0.5 }, opts).ok).toBe(true);
    expect(decide("food", { ...t, globalDayUsd: 15 }, opts)).toMatchObject({
      ok: false,
      status: 503,
      error: "ai_paused",
    });
  });
});

describe("D-58 gate", () => {
  afterEach(() => vi.unstubAllGlobals());

  const env = {
    ENVIRONMENT: "staging",
    SUPABASE_URL: "https://staging.supabase.co",
    SUPABASE_ANON_KEY: "test-anon-key",
    SUPABASE_SERVICE_ROLE_KEY: "test-service-key",
    GEMINI_API_KEY: "test-fake-gemini-key",
  };
  const meal = {
    items: [{ name: "Chicken and rice", grams: 350, kcal: 500, protein: 40, carbs: 50, fat: 10 }],
    kcal: 500,
    protein: 40,
    carbs: 50,
    fat: 10,
    confidence: 0.8,
    questions: [],
  };

  function stub(state: Record<string, unknown>, inserted: unknown[]) {
    vi.stubGlobal(
      "fetch",
      vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
        const url = String(input);
        if (url.includes("/auth/v1/user"))
          return new Response(JSON.stringify({ id: "test-user-1" }));
        if (url.includes("/rpc/ai_budget_state")) return new Response(JSON.stringify(state));
        if (url.includes("/rest/v1/ai_calls")) {
          inserted.push(...(JSON.parse(String(init?.body)) as unknown[]));
          return new Response(null, { status: 201 });
        }
        return new Response(
          JSON.stringify({
            candidates: [{ content: { parts: [{ text: JSON.stringify(meal) }] } }],
            usageMetadata: {
              promptTokenCount: 1200,
              candidatesTokenCount: 300,
              thoughtsTokenCount: 700,
            },
          }),
        );
      }),
    );
  }

  const food = () =>
    app.request(
      "/v1/ai/food",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({ text: "chicken and rice" }),
      },
      env,
    );

  it("records the priced call after a successful request", async () => {
    const inserted: Array<Record<string, unknown>> = [];
    stub({ grant_tier: null, subscription_active: true, month_usd: 0.4, day_usd: 0.01 }, inserted);
    const res = await food();
    expect(res.status).toBe(200);
    expect(inserted).toHaveLength(1);
    expect(inserted[0]).toMatchObject({
      user_id: "test-user-1",
      feature: "food",
      input_tokens: 1200,
      output_tokens: 1000,
      status: "ok",
    });
    expect(Number(inserted[0]?.cost_usd)).toBeGreaterThan(0);
  });

  it("blocks before calling Gemini when the budget is spent", async () => {
    const inserted: unknown[] = [];
    stub({ subscription_active: true, month_usd: 2.5 }, inserted);
    const res = await food();
    expect(res.status).toBe(429);
    expect(await res.json()).toMatchObject({ error: "ai_budget", scope: "month", tier: "premium" });
    expect(inserted).toHaveLength(0);
  });

  it("tells the app its tier and remaining budget", async () => {
    stub({ grant_tier: "tester", month_usd: 1.25 }, []);
    const res = await app.request(
      "/v1/me/entitlements",
      { headers: { Authorization: "Bearer test-token" } },
      env,
    );
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({
      tier: "tester",
      premium: true,
      budget: { monthUsd: 5, spentMonthUsd: 1.25 },
    });
  });

  it("fails closed in production when metering isn't configured", async () => {
    stub({}, []);
    const res = await app.request(
      "/v1/ai/food",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({ text: "x" }),
      },
      { ...env, ENVIRONMENT: "production", SUPABASE_SERVICE_ROLE_KEY: undefined },
    );
    expect(res.status).toBe(503);
  });
});
