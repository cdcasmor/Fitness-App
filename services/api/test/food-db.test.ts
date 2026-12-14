import { afterEach, describe, expect, it, vi } from "vitest";
import app from "../src/index";

const baseEnv = {
  ENVIRONMENT: "test",
  SUPABASE_URL: "https://staging.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
};

const authHeaders = { Authorization: "Bearer test-token" };

function withAuth(inner: (url: string, init?: RequestInit) => Promise<Response>) {
  return vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    if (url.includes("/auth/v1/user")) {
      return new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 });
    }
    return inner(url, init);
  });
}

describe("Food database routes (GET /v1/food/search & /v1/food/barcode/:code)", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("requires authentication via requireUser", async () => {
    const res = await app.request("/v1/food/search?q=chicken", {}, baseEnv);
    expect(res.status).toBe(401);
  });

  it("proxies USDA FoodData Central via X-Api-Key header when FDC_API_KEY is configured", async () => {
    const seenUrls: string[] = [];
    const seenKeys: (string | undefined)[] = [];
    vi.stubGlobal(
      "fetch",
      withAuth(async (url, init) => {
        seenUrls.push(url);
        seenKeys.push((init?.headers as Record<string, string> | undefined)?.["X-Api-Key"]);
        return new Response(
          JSON.stringify({
            foods: [
              {
                fdcId: 171077,
                description: "Chicken breast, raw",
                foodNutrients: [
                  { nutrientNumber: "208", value: 120 },
                  { nutrientNumber: "203", value: 22.5 },
                  { nutrientNumber: "205", value: 0 },
                  { nutrientNumber: "204", value: 2.6 },
                ],
              },
            ],
          }),
          { status: 200, headers: { "content-type": "application/json" } },
        );
      }),
    );

    const res = await app.request(
      "/v1/food/search?q=chicken",
      { headers: authHeaders },
      { ...baseEnv, FDC_API_KEY: "test-fake-fdc-key" },
    );
    expect(res.status).toBe(200);
    expect(seenUrls[0]).toContain("api.nal.usda.gov");
    expect(seenUrls[0]).not.toContain("test-fake-fdc-key");
    expect(seenKeys[0]).toBe("test-fake-fdc-key");

    const body = (await res.json()) as {
      provider: string;
      items: Array<{ id: string; kcalPer100g: number; proteinPer100g: number }>;
    };
    expect(body.provider).toBe("fdc");
    expect(body.items[0]).toMatchObject({
      id: "fdc:171077",
      kcalPer100g: 120,
      proteinPer100g: 22.5,
    });
  });

  it("falls back to Open Food Facts when FDC_API_KEY is absent", async () => {
    vi.stubGlobal(
      "fetch",
      withAuth(
        async () =>
          new Response(
            JSON.stringify({
              products: [
                {
                  code: "5000159407236",
                  product_name: "Rolled Oats",
                  brands: "Test Brand",
                  nutriments: {
                    "energy-kcal_100g": 379,
                    proteins_100g: 13.2,
                    carbohydrates_100g: 67.7,
                    fat_100g: 6.5,
                  },
                },
              ],
            }),
            { status: 200, headers: { "content-type": "application/json" } },
          ),
      ),
    );

    const res = await app.request("/v1/food/search?q=oats", { headers: authHeaders }, baseEnv);
    expect(res.status).toBe(200);
    const body = (await res.json()) as {
      provider: string;
      items: Array<{ id: string; kcalPer100g: number; carbsPer100g: number }>;
    };
    expect(body.provider).toBe("open_food_facts");
    expect(body.items[0]).toMatchObject({
      id: "off:5000159407236",
      kcalPer100g: 379,
      carbsPer100g: 67.7,
    });
  });

  it("looks up barcode on Open Food Facts and validates barcode format", async () => {
    vi.stubGlobal(
      "fetch",
      withAuth(
        async () =>
          new Response(
            JSON.stringify({
              status: 1,
              product: {
                code: "0737628064502",
                product_name: "Greek Yogurt 0%",
                brands: "Dairy Co",
                nutriments: {
                  "energy-kcal_100g": 59,
                  proteins_100g: 10.2,
                  carbohydrates_100g: 3.6,
                  fat_100g: 0.4,
                },
              },
            }),
            { status: 200, headers: { "content-type": "application/json" } },
          ),
      ),
    );

    const bad = await app.request("/v1/food/barcode/abc", { headers: authHeaders }, baseEnv);
    expect(bad.status).toBe(400);

    const ok = await app.request(
      "/v1/food/barcode/0737628064502",
      { headers: authHeaders },
      baseEnv,
    );
    expect(ok.status).toBe(200);
    const body = (await ok.json()) as {
      found: boolean;
      item: { name: string; kcalPer100g: number; proteinPer100g: number } | null;
    };
    expect(body.found).toBe(true);
    expect(body.item).toMatchObject({
      name: "Greek Yogurt 0%",
      kcalPer100g: 59,
      proteinPer100g: 10.2,
    });
  });
});
