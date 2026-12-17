import { describe, expect, it, vi } from "vitest";
import app from "../src/index";

/** Opt-in live smoke test against the real Gemini API (CI diag only): LIVE_GEMINI=1 GEMINI_API_KEY=… */
const live = process.env.LIVE_GEMINI === "1" && !!process.env.GEMINI_API_KEY;

describe.skipIf(!live)("live Gemini: /v1/ai/refine", () => {
  const env = {
    ENVIRONMENT: "test",
    GEMINI_API_KEY: process.env.GEMINI_API_KEY,
    SUPABASE_URL: "https://example.supabase.co",
    SUPABASE_ANON_KEY: "test-anon-key",
  };
  const realFetch = globalThis.fetch;
  const slots = [
    {
      sessionIndex: 0,
      order: 0,
      block: 1,
      exerciseId: "bench_bb",
      sets: 4,
      loadKg: 80,
      equipment: "barbell",
    },
    {
      sessionIndex: 1,
      order: 0,
      block: 1,
      exerciseId: "deadlift_bb",
      sets: 3,
      loadKg: 120,
      equipment: "barbell",
    },
  ];

  for (const text of [
    "Too much volume this week",
    "Lower back sore on deadlifts",
    "Feeling weak — drop weights slightly",
    "Focus more on upper back",
  ]) {
    it(`classifies: ${text}`, async () => {
      await new Promise((r) => setTimeout(r, 4000));
      vi.stubGlobal("fetch", (url: string, init?: RequestInit) =>
        String(url).includes("/auth/v1/user")
          ? Promise.resolve(new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 }))
          : realFetch(url, init),
      );
      const res = await app.request(
        "/v1/ai/refine",
        {
          method: "POST",
          headers: { "content-type": "application/json", Authorization: "Bearer t" },
          body: JSON.stringify({ text, slots, ownedEquipment: ["barbell", "dumbbell"] }),
        },
        env,
      );
      const body = await res.text();
      console.log(text, "->", res.status, body.slice(0, 200));
      expect(res.status).toBe(200);
    }, 60_000);
  }
});

describe.skipIf(!live)("live Gemini: every AI route (latency report)", () => {
  const env = {
    ENVIRONMENT: "test",
    GEMINI_API_KEY: process.env.GEMINI_API_KEY,
    SUPABASE_URL: "https://example.supabase.co",
    SUPABASE_ANON_KEY: "test-anon-key",
  };
  const realFetch = globalThis.fetch;
  const routes: Array<[string, unknown]> = [
    [
      "/v1/ai/food",
      { text: "Chicken breast 8 oz with white rice, cucumber and bok choy", units: "imperial" },
    ],
    [
      "/v1/ai/program",
      {
        goal: "hypertrophy",
        experience: "intermediate",
        daysPerWeek: 4,
        equipment: ["barbell", "dumbbell", "machine", "cable"],
        sessionLengthMin: 60,
      },
    ],
    [
      "/v1/ai/insights",
      {
        weekLabel: "Week 1",
        sessionsCompleted: 3,
        sessionsPlanned: 4,
        totalVolumeKg: 12000,
        priorVolumeKg: 11000,
        averageRpe: 8,
        nutritionOnTargetDays: 4,
        nutritionLoggedDays: 6,
        avgKcal: 2600,
        kcalTarget: 2700,
        avgProteinG: 170,
        proteinTargetG: 180,
        prs: [],
      },
    ],
  ];
  for (const [route, payload] of routes) {
    it(`responds within the app's wait: ${route}`, async () => {
      vi.stubGlobal("fetch", (url: string, init?: RequestInit) =>
        String(url).includes("/auth/v1/user")
          ? Promise.resolve(new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 }))
          : realFetch(url, init),
      );
      const t = Date.now();
      const res = await app.request(
        route,
        {
          method: "POST",
          headers: { "content-type": "application/json", Authorization: "Bearer t" },
          body: JSON.stringify(payload),
        },
        env,
      );
      const body = await res.text();
      console.log(route, "->", res.status, `${Date.now() - t} ms`, body.slice(0, 160));
      expect(res.status).toBe(200);
    }, 120_000);
  }
});

describe.skipIf(!live)("live Gemini: model latency probe", () => {
  for (const model of ["gemini-4-hydrogen", "gemini-3.8-flash"]) {
    it(`probe ${model}`, async () => {
      vi.unstubAllGlobals();
      const t = Date.now();
      const res = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
        {
          method: "POST",
          headers: {
            "content-type": "application/json",
            "x-goog-api-key": process.env.GEMINI_API_KEY ?? "",
          },
          body: JSON.stringify({
            contents: [
              {
                role: "user",
                parts: [
                  { text: 'Return JSON {"kcal": number} for 8 oz chicken breast with 1 cup rice.' },
                ],
              },
            ],
            generationConfig: { responseMimeType: "application/json" },
          }),
        },
      );
      const body = await res.text();
      console.log(
        "probe",
        model,
        "->",
        res.status,
        `${Date.now() - t} ms`,
        body.replace(/\s+/g, " ").slice(0, 120),
      );
      expect(res.status).toBe(200);
    }, 90_000);
  }
});

/**
 * W1.5 (D-58): can food logging move from Hydrogen to Flash Lite without losing accuracy?
 * Reference kcal are approximate USDA-style totals; what matters is the gap between models.
 */
describe.skipIf(!live)("live Gemini: food model comparison", () => {
  const meals: Array<[string, number]> = [
    ["8 oz grilled chicken breast with 1 cup cooked white rice", 580],
    ["2 large eggs scrambled in 1 tsp butter, 2 slices whole wheat toast", 350],
    ["Big Mac and medium fries", 910],
    ["1 cup 2% Greek yogurt, 1/2 cup blueberries, 1 tbsp honey", 256],
    ["6 oz baked salmon, 1 cup roasted broccoli, 1 medium baked potato", 565],
  ];
  const realFetch = globalThis.fetch;
  const results: Record<
    string,
    { errPct: number[]; ms: number[]; inTok: number[]; outTok: number[] }
  > = {};
  for (const model of ["gemini-4-hydrogen", "gemini-3.5-flash-lite"]) {
    it(`food accuracy on ${model}`, async () => {
      const r: { errPct: number[]; ms: number[]; inTok: number[]; outTok: number[] } = {
        errPct: [],
        ms: [],
        inTok: [],
        outTok: [],
      };
      results[model] = r;
      vi.stubGlobal("fetch", async (url: string, init?: RequestInit) => {
        if (String(url).includes("/auth/v1/user"))
          return new Response(JSON.stringify({ id: `test-user-${model}` }));
        const res = await realFetch(url, init);
        const body = (await res
          .clone()
          .json()
          .catch(() => null)) as {
          usageMetadata?: {
            promptTokenCount?: number;
            candidatesTokenCount?: number;
            thoughtsTokenCount?: number;
          };
        } | null;
        const u = body?.usageMetadata;
        if (u) {
          r.inTok.push(u.promptTokenCount ?? 0);
          r.outTok.push((u.candidatesTokenCount ?? 0) + (u.thoughtsTokenCount ?? 0));
        }
        return res;
      });
      const env = {
        ENVIRONMENT: "test",
        GEMINI_API_KEY: process.env.GEMINI_API_KEY,
        SUPABASE_URL: "https://example.supabase.co",
        SUPABASE_ANON_KEY: "test-anon-key",
        AI_MODEL_FAST: model,
      };
      for (const [text, ref] of meals) {
        const t = Date.now();
        const res = await app.request(
          "/v1/ai/food",
          {
            method: "POST",
            headers: { "content-type": "application/json", Authorization: "Bearer t" },
            body: JSON.stringify({ text, units: "imperial" }),
          },
          env,
        );
        r.ms.push(Date.now() - t);
        const json = (await res.json().catch(() => ({}))) as { kcal?: number };
        expect(res.status).toBe(200);
        r.errPct.push(Math.abs((json.kcal ?? 0) - ref) / ref);
      }
      const avg = (a: number[]) => a.reduce((s, x) => s + x, 0) / Math.max(1, a.length);
      console.log(
        JSON.stringify({
          model,
          meanAbsErrPct: Math.round(avg(r.errPct) * 1000) / 10,
          meanMs: Math.round(avg(r.ms)),
          meanInputTokens: Math.round(avg(r.inTok)),
          meanOutputTokens: Math.round(avg(r.outTok)),
        }),
      );
      vi.unstubAllGlobals();
    }, 300_000);
  }
});
