import { afterEach, describe, expect, it, vi } from "vitest";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  SUPABASE_URL: "https://staging.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
  GEMINI_API_KEY: "test-fake-gemini-key",
  AI_MODEL_FAST: "gemini-4-hydrogen",
  AI_MODEL_VISION: "gemini-4-neon",
};

const mealReply = {
  items: [
    { name: "Grilled chicken breast", grams: 200, kcal: 330, protein: 62, carbs: 0, fat: 7 },
    { name: "Jasmine rice", grams: 150, kcal: 195, protein: 4, carbs: 42, fat: 0.5 },
  ],
  kcal: 525,
  protein: 66,
  carbs: 42,
  fat: 7.5,
  confidence: 0.88,
  questions: ["Was any cooking oil used?"],
};

function geminiJson(text: string) {
  return new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text }] } }] }), {
    status: 200,
    headers: { "content-type": "application/json" },
  });
}

describe("POST /v1/ai/food", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("analyzes a typed meal on Flash Lite (W1.5) and returns normalized totals", async () => {
    const urls: string[] = [];
    const apiKeys: (string | undefined)[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
        const url = String(input);
        if (url.includes("/auth/v1/user")) {
          return new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 });
        }
        urls.push(url);
        apiKeys.push((init?.headers as Record<string, string> | undefined)?.["x-goog-api-key"]);
        return geminiJson(JSON.stringify(mealReply));
      }),
    );

    const res = await app.request(
      "/v1/ai/food",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({ text: "200g grilled chicken and 150g jasmine rice" }),
      },
      env,
    );
    expect(res.status).toBe(200);
    expect(urls[0]).toContain("gemini-3.5-flash-lite");
    expect(urls[0]).not.toContain("key=");
    expect(urls[0]).not.toContain(env.GEMINI_API_KEY);
    expect(apiKeys[0]).toBe(env.GEMINI_API_KEY);
    const json = (await res.json()) as typeof mealReply;
    expect(json.kcal).toBe(525);
    expect(json.protein).toBe(66);
    expect(json.items).toHaveLength(2);
  });

  it("fetches private Supabase signed photo URL and calls Vision model", async () => {
    const urls: string[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn(async (input: string | URL | Request) => {
        const url = String(input);
        if (url.includes("/auth/v1/user")) {
          return new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 });
        }
        urls.push(url);
        if (url.startsWith("https://staging.supabase.co/storage")) {
          return new Response(new Uint8Array([255, 216, 255]), {
            status: 200,
            headers: { "content-type": "image/jpeg" },
          });
        }
        return geminiJson(JSON.stringify(mealReply));
      }),
    );

    const res = await app.request(
      "/v1/ai/food",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({
          signedImageUrl:
            "https://staging.supabase.co/storage/v1/object/sign/user_media/test-user-1/meal.jpg?token=abc",
        }),
      },
      env,
    );
    expect(res.status).toBe(200);
    expect(urls[1]).toContain("gemini-4-neon");
  });

  it("rejects untrusted signedImageUrl hosts to prevent SSRF", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 })),
    );
    const res = await app.request(
      "/v1/ai/food",
      {
        method: "POST",
        headers: { "content-type": "application/json", Authorization: "Bearer test-token" },
        body: JSON.stringify({ signedImageUrl: "https://evil.example.com/photo.jpg" }),
      },
      env,
    );
    expect(res.status).toBe(400);
  });
});
