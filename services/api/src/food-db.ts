/**
 * N1: Food database search & barcode proxy routes (behind requireUser middleware).
 * - GET /v1/food/search?q= proxies USDA FoodData Central when FDC_API_KEY is configured
 *   (sent via X-Api-Key header, never in URL), falling back to Open Food Facts (no key needed).
 * - GET /v1/food/barcode/:code proxies Open Food Facts barcode lookup.
 */
import {
  FoodBarcodeResponseSchema,
  FoodSearchResponseSchema,
  type NormalizedFoodItem,
  NormalizedFoodItemSchema,
} from "@monolith/schemas";
import type { Context } from "hono";
import type { Env } from "./index";

const OFF_HEADERS = {
  "user-agent": "MONOLITH-Fitness/1.0 (https://github.com/cdcasmor/Fitness-App)",
};

function round1(value: unknown, max: number): number {
  const num = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(num) || num < 0) return 0;
  return Math.min(max, Math.round(num * 10) / 10);
}

interface FdcFood {
  fdcId?: number;
  description?: string;
  brandOwner?: string;
  brandName?: string;
  gtinUpc?: string;
  foodNutrients?: Array<{ nutrientNumber?: string; nutrientId?: number; value?: number }>;
}

function normalizeFdcFood(food: FdcFood): NormalizedFoodItem | null {
  const name = food.description?.trim();
  if (!name || !food.fdcId) return null;
  const find = (num: string, id: number) =>
    food.foodNutrients?.find((n) => n.nutrientNumber === num || n.nutrientId === id)?.value ?? 0;

  const parsed = NormalizedFoodItemSchema.safeParse({
    id: `fdc:${food.fdcId}`,
    source: "fdc",
    barcode: food.gtinUpc?.trim() || null,
    name: name.slice(0, 200),
    brand: (food.brandName ?? food.brandOwner)?.trim().slice(0, 120) || null,
    servingLabel: "100 g",
    servingGrams: 100,
    kcalPer100g: Math.round(round1(find("208", 1008), 1200)),
    proteinPer100g: round1(find("203", 1003), 100),
    carbsPer100g: round1(find("205", 1005), 100),
    fatPer100g: round1(find("204", 1004), 100),
  });
  return parsed.success ? parsed.data : null;
}

interface OffProduct {
  code?: string;
  product_name?: string;
  brands?: string;
  nutriments?: Record<string, unknown>;
}

function normalizeOffProduct(product: OffProduct): NormalizedFoodItem | null {
  const name = product.product_name?.trim();
  const code = product.code?.trim();
  if (!name || !code) return null;
  const n = product.nutriments ?? {};
  const kcal =
    n["energy-kcal_100g"] ?? (typeof n.energy_100g === "number" ? n.energy_100g / 4.184 : 0);

  const parsed = NormalizedFoodItemSchema.safeParse({
    id: `off:${code}`,
    source: "open_food_facts",
    barcode: code.length >= 4 && code.length <= 32 ? code : null,
    name: name.slice(0, 200),
    brand: product.brands?.split(",")[0]?.trim().slice(0, 120) || null,
    servingLabel: "100 g",
    servingGrams: 100,
    kcalPer100g: Math.round(round1(kcal, 1200)),
    proteinPer100g: round1(n.proteins_100g, 100),
    carbsPer100g: round1(n.carbohydrates_100g, 100),
    fatPer100g: round1(n.fat_100g, 100),
  });
  return parsed.success ? parsed.data : null;
}

async function searchFdc(query: string, apiKey: string): Promise<NormalizedFoodItem[] | null> {
  const res = await fetch("https://api.nal.usda.gov/fdc/v1/foods/search", {
    method: "POST",
    headers: { "content-type": "application/json", "X-Api-Key": apiKey },
    body: JSON.stringify({ query, pageSize: 20, dataType: ["Foundation", "SR Legacy", "Branded"] }),
  }).catch(() => null);
  if (!res?.ok) return null;
  const json = (await res.json().catch(() => null)) as { foods?: FdcFood[] } | null;
  if (!Array.isArray(json?.foods)) return null;
  return json.foods.map(normalizeFdcFood).filter((x): x is NormalizedFoodItem => x !== null);
}

async function searchOpenFoodFacts(query: string): Promise<NormalizedFoodItem[] | null> {
  const params = new URLSearchParams({
    search_terms: query,
    search_simple: "1",
    action: "process",
    json: "1",
    page_size: "20",
    fields: "code,product_name,brands,nutriments",
  });
  const res = await fetch(`https://world.openfoodfacts.org/cgi/search.pl?${params.toString()}`, {
    headers: OFF_HEADERS,
  }).catch(() => null);
  if (!res?.ok) return null;
  const json = (await res.json().catch(() => null)) as { products?: OffProduct[] } | null;
  if (!Array.isArray(json?.products)) return null;
  return json.products.map(normalizeOffProduct).filter((x): x is NormalizedFoodItem => x !== null);
}

export async function handleFoodSearch(c: Context<{ Bindings: Env }>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  const query = (c.req.query("q") ?? "").trim();
  if (query.length < 1 || query.length > 120) {
    return c.json({ error: "invalid_query", requestId }, 400);
  }

  let provider: "fdc" | "open_food_facts" = "open_food_facts";
  let items: NormalizedFoodItem[] | null = null;

  if (c.env?.FDC_API_KEY) {
    items = await searchFdc(query, c.env.FDC_API_KEY);
    if (items !== null) provider = "fdc";
  }
  if (items === null) {
    provider = "open_food_facts";
    items = await searchOpenFoodFacts(query);
  }

  const status = items === null ? 502 : 200;
  console.log(
    JSON.stringify({
      requestId,
      route: "GET /v1/food/search",
      provider,
      status,
      latencyMs: Date.now() - startedAt,
    }),
  );
  if (items === null) return c.json({ error: "food_upstream_error", requestId }, 502);

  const payload = FoodSearchResponseSchema.parse({ query, provider, items: items.slice(0, 30) });
  return c.json(payload, 200);
}

export async function handleFoodBarcode(c: Context<{ Bindings: Env }>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  const code = (c.req.param("code") ?? "").trim();
  if (!/^\d{6,18}$/.test(code)) {
    return c.json({ error: "invalid_barcode", requestId }, 400);
  }

  const url = `https://world.openfoodfacts.org/api/v2/product/${encodeURIComponent(code)}.json?fields=code,product_name,brands,nutriments`;
  const res = await fetch(url, { headers: OFF_HEADERS }).catch(() => null);
  if (!res?.ok && res?.status !== 404) {
    console.log(
      JSON.stringify({
        requestId,
        route: "GET /v1/food/barcode",
        status: 502,
        latencyMs: Date.now() - startedAt,
      }),
    );
    return c.json({ error: "food_upstream_error", requestId }, 502);
  }

  const json = (await res?.json().catch(() => null)) as {
    status?: number;
    product?: OffProduct;
  } | null;
  const item =
    json?.status === 1 && json.product ? normalizeOffProduct({ ...json.product, code }) : null;
  console.log(
    JSON.stringify({
      requestId,
      route: "GET /v1/food/barcode",
      found: item !== null,
      status: 200,
      latencyMs: Date.now() - startedAt,
    }),
  );
  return c.json(
    FoodBarcodeResponseSchema.parse({ barcode: code, found: item !== null, item }),
    200,
  );
}
