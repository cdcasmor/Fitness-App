import { FoodAnalyzeResponseSchema } from "@monolith/schemas";
import { describe, expect, it, vi } from "vitest";
import { geminiText } from "../src/gemini";
import app from "../src/index";

const live = process.env.LIVE_GEMINI === "1" && Boolean(process.env.GEMINI_API_KEY);
// The API is typed for Workers (no Node types), so load fs by a computed specifier in this Node-only test.
const fsModule = "node:fs";
const { readFileSync } = (await import(fsModule)) as { readFileSync: (u: URL) => Uint8Array };
const photo = readFileSync(
  new URL("../../../test-fixtures/images/fake-meal-plate.jpg", import.meta.url),
);

/** Photo-only food logs (no text), as the app sends them. Logs why replies fail; never the key. */
describe.skipIf(!live)("live Gemini: food photo", () => {
  const realFetch = globalThis.fetch;
  for (const model of ["gemini-4-hydrogen", "gemini-3.5-flash-lite"]) {
    it(`photo-only food log on ${model}`, async () => {
      const outcomes: string[] = [];
      vi.stubGlobal("fetch", async (url: string, init?: RequestInit) => {
        const u = String(url);
        if (u.includes("/auth/v1/user"))
          return new Response(JSON.stringify({ id: `test-user-photo-${model}` }));
        if (u.startsWith("https://example.supabase.co/storage/"))
          return new Response(photo as unknown as ArrayBuffer, {
            headers: { "content-type": "image/jpeg" },
          });
        const res = await realFetch(url, init);
        const body = await res
          .clone()
          .json()
          .catch(() => null);
        const text = geminiText(body);
        let why = "ok";
        try {
          const parsed = FoodAnalyzeResponseSchema.safeParse(JSON.parse(text));
          if (!parsed.success)
            why = parsed.error.issues
              .map((i) => `${i.path.join(".")}: ${i.message}`)
              .slice(0, 6)
              .join(" | ");
        } catch {
          why = `not JSON (len ${text.length}, finish ${JSON.stringify((body as { candidates?: Array<{ finishReason?: string }> })?.candidates?.[0]?.finishReason)})`;
        }
        console.log(JSON.stringify({ model, attempt: why, sample: text.slice(0, 400) }));
        return res;
      });
      const env = {
        ENVIRONMENT: "test",
        GEMINI_API_KEY: process.env.GEMINI_API_KEY,
        SUPABASE_URL: "https://example.supabase.co",
        SUPABASE_ANON_KEY: "test-anon-key",
        AI_MODEL_VISION: model,
      };
      for (let i = 0; i < 3; i++) {
        const res = await app.request(
          "/v1/ai/food",
          {
            method: "POST",
            headers: { "content-type": "application/json", Authorization: "Bearer t" },
            body: JSON.stringify({
              signedImageUrl: "https://example.supabase.co/storage/v1/object/sign/meal.jpg?token=x",
              units: "metric",
            }),
          },
          env,
        );
        outcomes.push(String(res.status));
      }
      console.log(JSON.stringify({ model, statuses: outcomes }));
      vi.unstubAllGlobals();
      expect(outcomes.length).toBe(3);
    }, 180_000);
  }
});
