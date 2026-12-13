import { afterEach, describe, expect, it, vi } from "vitest";
import { resetRateLimitsForTests } from "../src/gemini";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  GEMINI_API_KEY: "test-fake-gemini-key",
  AI_MODEL_REASONING: "gemini-4-neon",
};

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
  split: "Upper / Lower",
  periodization: "undulating",
  rationale: "Balanced 4-day hypertrophy block.",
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
    resetRateLimitsForTests();
  });

  it("validates catalog IDs, fills numbers with NSOD rules, and seeds deterministically", async () => {
    const seenSeeds: number[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn(async (_url: string | URL | Request, init?: RequestInit) => {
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
        {
          method: "POST",
          headers: { "content-type": "application/json", "x-user-id": "test-user-1" },
          body: JSON.stringify(validRequest),
        },
        env,
      );

    const res1 = await post();
    const res2 = await post();
    expect(res1.status).toBe(200);
    expect(res2.status).toBe(200);
    expect(seenSeeds[0]).toBe(seenSeeds[1]);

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
      repMin: 3,
      repMax: 6,
      rpeTarget: 8.5,
      loadKg: 0,
    });
  });

  it("never gives beginners undulating periodization", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn().mockResolvedValue(geminiResponse(JSON.stringify(validProposal))),
    );
    const res = await app.request(
      "/v1/ai/program",
      {
        method: "POST",
        headers: { "content-type": "application/json", "x-user-id": "test-user-1" },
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
    const fetchMock = vi.fn(async () => geminiResponse(payload));
    vi.stubGlobal("fetch", fetchMock);

    const res = await app.request(
      "/v1/ai/program",
      {
        method: "POST",
        headers: { "content-type": "application/json", "x-user-id": "test-user-1" },
        body: JSON.stringify(validRequest),
      },
      env,
    );
    expect(res.status).toBe(422);
    expect(fetchMock).toHaveBeenCalledTimes(2);
  });

  it("retries once on invalid JSON and succeeds if second response is valid", async () => {
    const fetchMock = vi
      .fn()
      .mockResolvedValueOnce(geminiResponse("not-valid-json{{{"))
      .mockResolvedValueOnce(geminiResponse(JSON.stringify(validProposal)));
    vi.stubGlobal("fetch", fetchMock);

    const res = await app.request(
      "/v1/ai/program",
      {
        method: "POST",
        headers: { "content-type": "application/json", "x-user-id": "test-user-1" },
        body: JSON.stringify(validRequest),
      },
      env,
    );
    expect(res.status).toBe(200);
    expect(fetchMock).toHaveBeenCalledTimes(2);
  });
});
