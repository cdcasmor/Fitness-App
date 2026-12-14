import { afterEach, describe, expect, it, vi } from "vitest";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  SUPABASE_URL: "https://staging.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
  GEMINI_API_KEY: "test-fake-gemini-key",
  AI_MODEL_REASONING: "gemini-4-neon",
  AI_MODEL_VISION: "gemini-4-neon",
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

function geminiJson(obj: unknown) {
  return new Response(
    JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify(obj) }] } }] }),
    { status: 200, headers: { "content-type": "application/json" } },
  );
}

describe("POST /v1/ai/program-import", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("requires auth via requireUser", async () => {
    const res = await app.request(
      "/v1/ai/program-import",
      {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ text: "Day 1: Bench" }),
      },
      env,
    );
    expect(res.status).toBe(401);
  });

  it("maps unknown exercise IDs to closest catalog match, flags for confirmation, and fills NSOD numbers", async () => {
    const seenKeys: (string | undefined)[] = [];
    vi.stubGlobal(
      "fetch",
      withAuth(async (_url, init) => {
        seenKeys.push((init?.headers as Record<string, string> | undefined)?.["x-goog-api-key"]);
        return geminiJson({
          split: "Upper / Lower",
          rationale: "Parsed from pasted text.",
          sessions: [
            {
              label: "DAY 1",
              exercises: [
                { rawName: "Barbell Bench Press", catalogId: "bench_bb", block: 1 },
                { rawName: "Bulgarian Split Squat", catalogId: "invented_bulgarian_99", block: 2 },
              ],
            },
          ],
        });
      }),
    );

    const res = await app.request(
      "/v1/ai/program-import",
      {
        method: "POST",
        headers: authHeaders,
        body: JSON.stringify({
          text: "Day 1: Barbell Bench Press 5x5, Bulgarian Split Squat 3x10",
          experience: "beginner",
          goal: "strength",
          equipment: ["barbell", "dumbbell"],
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    expect(seenKeys[0]).toBe(env.GEMINI_API_KEY);

    const body = (await res.json()) as {
      periodization: string;
      weeks: number;
      unresolvedCount: number;
      sessions: Array<{
        exercises: Array<{
          exerciseId: string;
          matchedFromCatalog: boolean;
          alternatives: string[];
          sets: number;
          repMin: number;
          repMax: number;
          loadKg: number;
          rpeTarget: number;
        }>;
      }>;
    };
    expect(body.periodization).toBe("linear");
    expect(body.weeks).toBe(6);
    expect(body.unresolvedCount).toBe(1);
    expect(body.sessions[0]?.exercises[0]).toMatchObject({
      exerciseId: "bench_bb",
      matchedFromCatalog: true,
      sets: 3,
      repMin: 3,
      repMax: 5,
      loadKg: 0,
      rpeTarget: 8.5,
    });
    expect(body.sessions[0]?.exercises[1]).toMatchObject({
      exerciseId: "split_squat_db",
      matchedFromCatalog: false,
      sets: 3,
      repMin: 8,
      repMax: 12,
      loadKg: 0,
    });
    expect(body.sessions[0]?.exercises[1]?.alternatives.length).toBeGreaterThan(0);
  });

  it("accepts PDF inline attachment and passes inlineData to Gemini", async () => {
    let sawInlinePdf = false;
    vi.stubGlobal(
      "fetch",
      withAuth(async (_url, init) => {
        const raw = String(init?.body ?? "");
        sawInlinePdf = raw.includes("application/pdf");
        return geminiJson({
          split: "Push Pull",
          rationale: "Parsed from PDF.",
          sessions: [
            {
              label: "PUSH",
              exercises: [{ rawName: "Overhead Press", catalogId: "ohp_bb", block: 1 }],
            },
          ],
        });
      }),
    );

    const res = await app.request(
      "/v1/ai/program-import",
      {
        method: "POST",
        headers: authHeaders,
        body: JSON.stringify({
          mediaBase64: "JVBERi0xLjQKMSAwIG9iago8PD4+CmVuZG9iag==",
          mimeType: "application/pdf",
          experience: "intermediate",
          goal: "hypertrophy",
          equipment: ["barbell", "dumbbell"],
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    expect(sawInlinePdf).toBe(true);
  });
});
