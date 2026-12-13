import { afterEach, describe, expect, it, vi } from "vitest";
import { resetRefineRateLimitsForTests } from "../src/ai-refine";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  GEMINI_API_KEY: "test-fake-gemini-key",
  AI_MODEL_FAST: "gemini-4-hydrogen",
  SUPABASE_URL: "https://example.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
};

/** Answers Supabase's /auth/v1/user with a fake user; everything else goes to `inner`. */
function withAuth(inner: (url: string, init?: RequestInit) => Promise<Response>) {
  return vi.fn(async (url: string, init?: RequestInit) =>
    String(url).includes("/auth/v1/user")
      ? new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 })
      : inner(url, init),
  );
}

const sampleSlots = [
  {
    sessionIndex: 0,
    order: 0,
    block: 1 as const,
    exerciseId: "bench_bb",
    sets: 3,
    loadKg: 100,
    equipment: "barbell" as const,
  },
  {
    sessionIndex: 1,
    order: 0,
    block: 1 as const,
    exerciseId: "deadlift_bb",
    sets: 3,
    loadKg: 140,
    equipment: "barbell" as const,
  },
];

function geminiReply(obj: unknown) {
  return new Response(
    JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify(obj) }] } }] }),
    { status: 200, headers: { "content-type": "application/json" } },
  );
}

describe("POST /v1/ai/refine", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    resetRefineRateLimitsForTests();
  });

  it("maps 'too much volume' to deterministic -1 set delta", async () => {
    vi.stubGlobal(
      "fetch",
      withAuth(async () =>
        geminiReply({
          scope: "program",
          targets: ["all"],
          action: "reduce_volume",
          magnitude: 1,
          constraints: [],
          safety_flag: "none",
          confidence: 0.92,
        }),
      ),
    );
    const res = await app.request(
      "/v1/ai/refine",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({
          text: "Too much volume this week",
          slots: sampleSlots,
          ownedEquipment: ["barbell", "dumbbell"],
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    const body = (await res.json()) as { diffs: { setsBefore: number; setsAfter: number }[] };
    expect(body.diffs).toHaveLength(2);
    expect(body.diffs[0]).toMatchObject({ setsBefore: 3, setsAfter: 2 });
  });

  it("forces pain/soreness text to swap or hold and NEVER progresses", async () => {
    // Even if Gemini erroneously proposes increase_volume, safety guardrail overrides it.
    vi.stubGlobal(
      "fetch",
      withAuth(async () =>
        geminiReply({
          scope: "exercise",
          targets: ["deadlift_bb"],
          action: "increase_volume",
          magnitude: 2,
          constraints: [],
          safety_flag: "none",
          confidence: 0.85,
        }),
      ),
    );
    const res = await app.request(
      "/v1/ai/refine",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({
          text: "Lower back pain during deadlift",
          slots: sampleSlots,
          ownedEquipment: ["barbell", "dumbbell"],
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    const body = (await res.json()) as {
      intent: { action: string; safety_flag: string };
      safetyNotice: string | null;
      diffs: {
        exerciseId: string;
        newExerciseId: string;
        setsBefore: number;
        setsAfter: number;
        loadBeforeKg: number;
        loadAfterKg: number;
      }[];
    };
    expect(body.intent.safety_flag).toBe("pain");
    expect(body.intent.action).toBe("swap");
    expect(body.safetyNotice).toContain("professional");
    const first = body.diffs[0];
    expect(first).toBeDefined();
    if (first) {
      expect(first.newExerciseId).toBe("rdl_db");
      expect(first.setsAfter).toBeLessThanOrEqual(first.setsBefore);
      expect(first.loadAfterKg).toBeLessThanOrEqual(first.loadBeforeKg);
    }
  });

  it("asks clarifying chips when confidence < 0.6", async () => {
    vi.stubGlobal(
      "fetch",
      withAuth(async () =>
        geminiReply({
          scope: "program",
          targets: ["all"],
          action: "reduce_load",
          magnitude: 1,
          constraints: [],
          safety_flag: "none",
          confidence: 0.45,
        }),
      ),
    );
    const res = await app.request(
      "/v1/ai/refine",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({
          text: "change stuff",
          slots: sampleSlots,
          ownedEquipment: ["barbell"],
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    const body = (await res.json()) as {
      status: string;
      clarifyingChips: string[];
      diffs: unknown[];
    };
    expect(body.status).toBe("clarify");
    expect(body.clarifyingChips.length).toBeGreaterThan(0);
    expect(body.diffs).toHaveLength(0);
  });
});
