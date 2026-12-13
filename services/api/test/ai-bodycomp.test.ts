import { afterEach, describe, expect, it, vi } from "vitest";
import { smoothBodyCompEstimate } from "../src/bodycomp-smoothing";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  SUPABASE_URL: "https://staging.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
  GEMINI_API_KEY: "test-fake-gemini-key",
  AI_MODEL_VISION: "gemini-4-neon",
};

function geminiJson(obj: unknown) {
  return new Response(
    JSON.stringify({ candidates: [{ content: { parts: [{ text: JSON.stringify(obj) }] } }] }),
    { status: 200, headers: { "content-type": "application/json" } },
  );
}

describe("F-14 body-composition smoothing", () => {
  it("caps photo estimates to ±1.5% from baseline and averages 14-day window", () => {
    const now = new Date("2026-12-13T12:00:00Z");
    const res = smoothBodyCompEstimate({
      rawBfPct: 24.0,
      baselineBfPct: 18.0,
      now,
      history: [
        { date: "2026-12-08T12:00:00Z", bfPct: 18.0, isScanAnchor: true },
        { date: "2026-11-01T12:00:00Z", bfPct: 25.0, isScanAnchor: false }, // >14d ignored
      ],
    });
    expect(res.clampedToCap).toBe(true);
    expect(res.cappedBfPct).toBe(19.5);
    // Weighted average: (19.5*1 + 18.0*2) / 3 = 18.5
    expect(res.smoothedBfPct).toBe(18.5);
  });

  it("never caps scan anchors", () => {
    const res = smoothBodyCompEstimate({
      rawBfPct: 14.2,
      baselineBfPct: 18.0,
      history: [],
      isScanAnchor: true,
    });
    expect(res.clampedToCap).toBe(false);
    expect(res.smoothedBfPct).toBe(14.2);
  });
});

describe("POST /v1/ai/bodycomp and /v1/ai/scan-extract", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("estimates body fat from 3 private signed URLs and applies F-14 smoothing", async () => {
    const geminiUrls: string[] = [];
    const geminiKeys: (string | undefined)[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
        const url = String(input);
        if (url.includes("/auth/v1/user")) {
          return new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 });
        }
        if (url.startsWith("https://staging.supabase.co/storage")) {
          return new Response(new Uint8Array([1, 2, 3]), {
            status: 200,
            headers: { "content-type": "image/jpeg" },
          });
        }
        geminiUrls.push(url);
        geminiKeys.push((init?.headers as Record<string, string> | undefined)?.["x-goog-api-key"]);
        return geminiJson({ estimated_bf: 23.0, confidence_score: 0.78, notes: "Lighting clear." });
      }),
    );

    const res = await app.request(
      "/v1/ai/bodycomp",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({
          frontSignedUrl:
            "https://staging.supabase.co/storage/v1/object/sign/user_media/test-user-1/f.jpg?t=1",
          sideSignedUrl:
            "https://staging.supabase.co/storage/v1/object/sign/user_media/test-user-1/s.jpg?t=1",
          backSignedUrl:
            "https://staging.supabase.co/storage/v1/object/sign/user_media/test-user-1/b.jpg?t=1",
          baselineBfPct: 18.5,
          weightChange14dKg: -0.4,
          history: [],
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    expect(geminiUrls[0]).not.toContain("key=");
    expect(geminiUrls[0]).not.toContain(env.GEMINI_API_KEY);
    expect(geminiKeys[0]).toBe(env.GEMINI_API_KEY);
    const body = (await res.json()) as {
      rawBfPct: number;
      cappedBfPct: number;
      clampedToCap: boolean;
    };
    expect(body.rawBfPct).toBe(23.0);
    expect(body.cappedBfPct).toBe(20.0);
    expect(body.clampedToCap).toBe(true);
  });

  it("extracts structured metrics from an InBody printout signed URL", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async (input: string | URL | Request) => {
        const url = String(input);
        if (url.includes("/auth/v1/user")) {
          return new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 });
        }
        if (url.startsWith("https://staging.supabase.co/storage")) {
          return new Response(new Uint8Array([1, 2, 3]), {
            status: 200,
            headers: { "content-type": "image/jpeg" },
          });
        }
        return geminiJson({
          modality: "inbody",
          weightKg: 82.4,
          bodyFatPct: 16.8,
          skeletalMuscleMassKg: 39.2,
          leanBodyMassKg: 68.6,
          visceralFatLevel: 6,
          confidenceScore: 0.94,
          notes: "InBody 570 printout.",
        });
      }),
    );

    const res = await app.request(
      "/v1/ai/scan-extract",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({
          signedImageUrl:
            "https://staging.supabase.co/storage/v1/object/sign/user_media/test-user-1/inbody.jpg?t=1",
          modality: "inbody",
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    const body = (await res.json()) as {
      weightKg: number;
      bodyFatPct: number;
      skeletalMuscleMassKg: number;
    };
    expect(body.weightKg).toBe(82.4);
    expect(body.bodyFatPct).toBe(16.8);
    expect(body.skeletalMuscleMassKg).toBe(39.2);
  });
});
