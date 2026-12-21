import { afterEach, describe, expect, it, vi } from "vitest";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  GEMINI_API_KEY: "test-fake-gemini-key",
  AI_MODEL_REASONING: "gemini-4-neon",
  SUPABASE_URL: "https://example.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
};

const authHeaders = {
  "content-type": "application/json",
  Authorization: "Bearer test-token",
};

function withAuth(inner: (url: string | URL | Request, init?: RequestInit) => Promise<Response>) {
  return vi.fn(async (url: string | URL | Request, init?: RequestInit) =>
    String(url).includes("/auth/v1/user")
      ? new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 })
      : inner(url, init),
  );
}

const validRequest = {
  goal: "hypertrophy",
  experience: "intermediate",
  daysPerWeek: 4,
  equipment: ["barbell", "dumbbell", "cable", "machine"],
  sessionLengthMin: 60,
};

function geminiResponse(text: string) {
  return new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text }] } }] }), {
    status: 200,
    headers: { "content-type": "application/json" },
  });
}

const validProposal = {
  splitType: "upper_lower",
  split: "Upper / Lower",
  periodization: "undulating",
  whyItFits: [
    "You train four days a week, so upper / lower hits every muscle twice.",
    "Sixty-minute sessions leave room for two compound lifts and three accessories.",
  ],
  sessions: [
    {
      label: "UPPER A",
      blocks: [
        { block: 1, exerciseIds: ["bench_bb", "row_bb"] },
        { block: 2, exerciseIds: ["incline_db", "pulldown"] },
        { block: 3, exerciseIds: ["curl_db"] },
      ],
    },
    {
      label: "LOWER A",
      blocks: [
        { block: 1, exerciseIds: ["squat_bb"] },
        { block: 2, exerciseIds: ["rdl_bb"] },
        { block: 3, exerciseIds: ["calf_m"] },
      ],
    },
  ],
};

describe("POST /v1/ai/program", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("validates catalog IDs, fills numbers with NSOD rules, and seeds deterministically", async () => {
    const seenSeeds: number[] = [];
    const seenUrls: string[] = [];
    const seenApiKeys: (string | undefined)[] = [];
    vi.stubGlobal(
      "fetch",
      withAuth(async (url, init) => {
        seenUrls.push(String(url));
        const headers = init?.headers as Record<string, string> | undefined;
        seenApiKeys.push(headers?.["x-goog-api-key"]);
        const body = JSON.parse(String(init?.body)) as { generationConfig?: { seed?: number } };
        if (typeof body.generationConfig?.seed === "number") {
          seenSeeds.push(body.generationConfig.seed);
        }
        return geminiResponse(JSON.stringify(validProposal));
      }),
    );

    const post = () =>
      app.request(
        "/v1/ai/program",
        { method: "POST", headers: authHeaders, body: JSON.stringify(validRequest) },
        env,
      );

    const res1 = await post();
    const res2 = await post();
    expect(res1.status).toBe(200);
    expect(res2.status).toBe(200);
    expect(seenSeeds[0]).toBe(seenSeeds[1]);
    expect(seenUrls[0]).not.toContain("key=");
    expect(seenUrls[0]).not.toContain(env.GEMINI_API_KEY);
    expect(seenApiKeys[0]).toBe(env.GEMINI_API_KEY);

    const json1 = (await res1.json()) as {
      weeks: number;
      seed: number;
      sessions: { exercises: { sets: number; repMin: number; rpeTarget: number }[] }[];
    };
    const json2 = (await res2.json()) as { seed: number };
    expect(json1.seed).toBe(json2.seed);
    expect(json1.weeks).toBe(6);
    expect(json1.sessions[0]?.exercises[0]).toMatchObject({
      exerciseId: "bench_bb",
      sets: 3,
      repMin: 6,
      repMax: 10,
      rpeTarget: 8.5,
      loadKg: 0,
    });
  });

  it("assigns goal-specific Block 1 rep ranges (strength 3-5, hypertrophy 6-10, hybrid 3-6)", async () => {
    const { applyNsodStartingRules } = await import("../src/ai-program");
    for (const [goal, repMin, repMax, repsTarget] of [
      ["strength", 3, 5, 4],
      ["hypertrophy", 6, 10, 8],
      ["hybrid", 3, 6, 5],
    ] as const) {
      const program = applyNsodStartingRules(
        {
          goal,
          experience: "intermediate",
          daysPerWeek: 4,
          equipment: ["barbell", "dumbbell", "cable", "machine"],
          sessionLengthMin: 60,
        },
        validProposal as Parameters<typeof applyNsodStartingRules>[1],
        1,
      );
      expect(program.sessions[0]?.exercises[0]).toMatchObject({ repMin, repMax, repsTarget });
    }
  });

  it("passes the split type and why-it-fits sentences through to the app (program.design 3.0.0)", async () => {
    vi.stubGlobal(
      "fetch",
      withAuth(async () => geminiResponse(JSON.stringify(validProposal))),
    );
    const res = await app.request(
      "/v1/ai/program",
      { method: "POST", headers: authHeaders, body: JSON.stringify(validRequest) },
      env,
    );
    expect(res.status).toBe(200);
    const json = (await res.json()) as {
      splitType: string;
      whyItFits: string[];
      rationale: string;
    };
    expect(json.splitType).toBe("upper_lower");
    expect(json.whyItFits).toEqual(validProposal.whyItFits);
    expect(json.rationale).toBe(validProposal.whyItFits.join(" "));
  });

  it("the response schema sent to Gemini enforces split type and 2–4 sentences", async () => {
    let sent: { generationConfig?: { responseJsonSchema?: Record<string, unknown> } } = {};
    vi.stubGlobal(
      "fetch",
      withAuth(async (_url, init) => {
        sent = JSON.parse(String(init?.body));
        return geminiResponse(JSON.stringify(validProposal));
      }),
    );
    await app.request(
      "/v1/ai/program",
      { method: "POST", headers: authHeaders, body: JSON.stringify(validRequest) },
      env,
    );
    const schema = sent.generationConfig?.responseJsonSchema as {
      required: string[];
      properties: Record<string, { enum?: string[]; minItems?: number; maxItems?: number }>;
    };
    expect(schema.required).toEqual(
      expect.arrayContaining(["splitType", "split", "whyItFits", "sessions"]),
    );
    expect(schema.properties.splitType?.enum).toContain("upper_lower");
    expect(schema.properties.whyItFits).toMatchObject({ minItems: 2, maxItems: 4 });
  });

  it("trims a fifth why-it-fits sentence instead of failing", async () => {
    const five = {
      ...validProposal,
      whyItFits: [
        ...validProposal.whyItFits,
        ...validProposal.whyItFits,
        "One more sentence that is long enough.",
      ],
    };
    vi.stubGlobal(
      "fetch",
      withAuth(async () => geminiResponse(JSON.stringify(five))),
    );
    const res = await app.request(
      "/v1/ai/program",
      { method: "POST", headers: authHeaders, body: JSON.stringify(validRequest) },
      env,
    );
    expect(res.status).toBe(200);
    expect(((await res.json()) as { whyItFits: string[] }).whyItFits).toHaveLength(4);
  });

  it("never gives beginners undulating periodization", async () => {
    vi.stubGlobal(
      "fetch",
      withAuth(async () => geminiResponse(JSON.stringify(validProposal))),
    );
    const res = await app.request(
      "/v1/ai/program",
      {
        method: "POST",
        headers: authHeaders,
        body: JSON.stringify({ ...validRequest, experience: "beginner" }),
      },
      env,
    );
    expect(res.status).toBe(200);
    const json = (await res.json()) as { periodization: string };
    expect(json.periodization).toBe("linear");
  });

  it("rejects unknown exercise IDs after one retry", async () => {
    const payload = JSON.stringify({
      ...validProposal,
      sessions: [{ label: "DAY 1", blocks: [{ block: 1, exerciseIds: ["invented_move_99"] }] }],
    });
    const geminiMock = vi.fn(async () => geminiResponse(payload));
    vi.stubGlobal("fetch", withAuth(geminiMock));

    const res = await app.request(
      "/v1/ai/program",
      { method: "POST", headers: authHeaders, body: JSON.stringify(validRequest) },
      env,
    );
    expect(res.status).toBe(422);
    expect(geminiMock).toHaveBeenCalledTimes(2);
  });

  it("retries once on invalid JSON and succeeds if second response is valid", async () => {
    let calls = 0;
    const geminiMock = vi.fn(async () => {
      calls += 1;
      return calls === 1
        ? geminiResponse("not-valid-json{{{")
        : geminiResponse(JSON.stringify(validProposal));
    });
    vi.stubGlobal("fetch", withAuth(geminiMock));

    const res = await app.request(
      "/v1/ai/program",
      { method: "POST", headers: authHeaders, body: JSON.stringify(validRequest) },
      env,
    );
    expect(res.status).toBe(200);
    expect(geminiMock).toHaveBeenCalledTimes(2);
  });
});

describe("R4-3 custom goal + profile context", () => {
  it("accepts customGoal and onboarding context in the request schema", async () => {
    const { ProgramRequestSchema } = await import("@monolith/schemas");
    const parsed = ProgramRequestSchema.safeParse({
      goal: "hypertrophy",
      experience: "intermediate",
      daysPerWeek: 4,
      equipment: ["barbell"],
      customGoal: "run a half marathon in May while keeping strength",
      bodyGoal: "recomp",
      dailySteps: 9000,
      ageYears: 30,
    });
    expect(parsed.success).toBe(true);
    expect(
      ProgramRequestSchema.safeParse({
        goal: "hypertrophy",
        experience: "intermediate",
        daysPerWeek: 4,
        equipment: ["barbell"],
        customGoal: "x".repeat(301),
      }).success,
    ).toBe(false);
  });
});
