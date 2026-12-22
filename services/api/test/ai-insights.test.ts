import { afterEach, describe, expect, it, vi } from "vitest";
import { computeWeeklyMetrics } from "../src/ai-insights";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  SUPABASE_URL: "https://staging.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
  GEMINI_API_KEY: "test-fake-gemini-key",
  AI_MODEL_FAST: "gemini-4-hydrogen",
};

const authHeaders = {
  "content-type": "application/json",
  Authorization: "Bearer test-token",
};

function withAuth(inner: (url: string, init?: RequestInit) => Promise<Response>) {
  return vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    if (url.includes("/auth/v1/user")) {
      return new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 });
    }
    return inner(url, init);
  });
}

function geminiJson(text: string) {
  return new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text }] } }] }), {
    status: 200,
    headers: { "content-type": "application/json" },
  });
}

const sampleRequest = {
  weekLabel: "Week 3 of 6",
  sessionsCompleted: 3,
  sessionsPlanned: 4,
  totalVolumeKg: 13200,
  priorVolumeKg: 12000,
  averageRpe: 8.2,
  nutritionOnTargetDays: 5,
  nutritionLoggedDays: 6,
  avgKcal: 2450,
  kcalTarget: 2500,
  avgProteinG: 178,
  proteinTargetG: 180,
  prs: [{ exerciseId: "bench_bb", name: "Barbell Bench Press", e1rmKg: 108 }],
};

const validNarrative = {
  headline: "Strong volume progression with steady fueling",
  summary: "You completed 3 of 4 planned sessions and pushed weekly tonnage up 10% at RPE 8.2.",
  highlights: [
    "Bench Press hit an estimated 108 kg 1RM.",
    "5 of 7 days landed within your calorie target.",
  ],
  focusNextWeek: "Complete all 4 scheduled sessions while keeping protein steady.",
};

describe("POST /v1/ai/insights", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("requires authentication via requireUser", async () => {
    const res = await app.request(
      "/v1/ai/insights",
      {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify(sampleRequest),
      },
      env,
    );
    expect(res.status).toBe(401);
  });

  it("computes deterministic metrics server-side and returns Gemini narrative with header key", async () => {
    const seenUrls: string[] = [];
    const seenKeys: (string | undefined)[] = [];
    vi.stubGlobal(
      "fetch",
      withAuth(async (url, init) => {
        seenUrls.push(url);
        seenKeys.push((init?.headers as Record<string, string> | undefined)?.["x-goog-api-key"]);
        return geminiJson(JSON.stringify(validNarrative));
      }),
    );

    const res = await app.request(
      "/v1/ai/insights",
      { method: "POST", headers: authHeaders, body: JSON.stringify(sampleRequest) },
      env,
    );
    expect(res.status).toBe(200);
    expect(seenUrls[0]).not.toContain("key=");
    expect(seenKeys[0]).toBe(env.GEMINI_API_KEY);

    const body = (await res.json()) as {
      metrics: {
        adherencePct: number;
        volumeDeltaPct: number;
        nutritionConsistencyPct: number;
        totalVolumeKg: number;
      };
      narrative: typeof validNarrative;
    };
    expect(body.metrics.adherencePct).toBe(75);
    expect(body.metrics.volumeDeltaPct).toBe(10);
    expect(body.metrics.nutritionConsistencyPct).toBe(71);
    expect(body.metrics.totalVolumeKg).toBe(13200);
    expect(body.narrative.headline).toBe(validNarrative.headline);
  });

  it("keeps empty comparisons out of the coach's data and real ones in", async () => {
    const prompts: string[] = [];
    vi.stubGlobal(
      "fetch",
      withAuth(async (_url, init) => {
        prompts.push(String(init?.body));
        return geminiJson(JSON.stringify(validNarrative));
      }),
    );
    const send = (extra: object) =>
      app.request(
        "/v1/ai/insights",
        {
          method: "POST",
          headers: authHeaders,
          body: JSON.stringify({ ...sampleRequest, hardSets: 62, ...extra }),
        },
        env,
      );
    expect((await send({ priorHardSets: 0 })).status).toBe(200);
    expect((await send({ priorHardSets: 50, liftsImproved: 2, liftsCompared: 5 })).status).toBe(
      200,
    );
    const stats = prompts.map((p) => p.slice(p.indexOf("WEEKLY_STATS_JSON")));
    expect(stats[0]).toContain("hardSets");
    expect(stats[0]).not.toContain("hardSetsDelta");
    expect(stats[0]).not.toContain("liftsCompared");
    expect(stats[1]).toContain("hardSetsDelta");
    expect(stats[1]).toContain("liftsCompared");
  });

  it("retries once on invalid Gemini JSON and succeeds on second try", async () => {
    let calls = 0;
    vi.stubGlobal(
      "fetch",
      withAuth(async () => {
        calls += 1;
        return calls === 1 ? geminiJson("{broken") : geminiJson(JSON.stringify(validNarrative));
      }),
    );

    const res = await app.request(
      "/v1/ai/insights",
      { method: "POST", headers: authHeaders, body: JSON.stringify(sampleRequest) },
      env,
    );
    expect(res.status).toBe(200);
    expect(calls).toBe(2);
  });
});

describe("computeWeeklyMetrics hard sets and lift progress (22 Dec)", () => {
  const base = {
    weekLabel: "Week 2 of 6",
    sessionsCompleted: 3,
    sessionsPlanned: 4,
    totalVolumeKg: 10000,
    priorVolumeKg: 9000,
    averageRpe: 8,
    nutritionOnTargetDays: 3,
    nutritionLoggedDays: 5,
    avgKcal: 0,
    kcalTarget: 0,
    avgProteinG: 0,
    proteinTargetG: 0,
    prs: [],
  };

  it("reports hard sets, their change and lifts improved", () => {
    const m = computeWeeklyMetrics({
      ...base,
      hardSets: 40,
      priorHardSets: 34,
      liftsImproved: 4,
      liftsCompared: 6,
    });
    expect(m.hardSets).toBe(40);
    expect(m.hardSetsDelta).toBe(6);
    expect(m.liftsImproved).toBe(4);
    expect(m.liftsCompared).toBe(6);
  });

  it("has no hard-set change without a prior week and never claims more improved than compared", () => {
    const m = computeWeeklyMetrics({
      ...base,
      hardSets: 12,
      priorHardSets: null,
      liftsImproved: 9,
      liftsCompared: 2,
    });
    expect(m.hardSetsDelta).toBeNull();
    expect(m.liftsImproved).toBe(2);
  });
});
