import { z } from "zod";

export const FoodDbSource = z.enum(["fdc", "open_food_facts"]);
export type FoodDbSource = z.infer<typeof FoodDbSource>;

/** Normalized per-100g food database entry returned by Worker food search & barcode endpoints (N1). */
export const NormalizedFoodItemSchema = z.object({
  id: z.string().min(1).max(120),
  source: FoodDbSource,
  barcode: z.string().min(4).max(32).nullable().default(null),
  name: z.string().min(1).max(200),
  brand: z.string().max(120).nullable().default(null),
  servingLabel: z.string().min(1).max(80).default("100 g"),
  servingGrams: z.number().positive().max(5000).default(100),
  kcalPer100g: z.number().min(0).max(1200),
  proteinPer100g: z.number().min(0).max(100),
  carbsPer100g: z.number().min(0).max(100),
  fatPer100g: z.number().min(0).max(100),
});
export type NormalizedFoodItem = z.infer<typeof NormalizedFoodItemSchema>;

export const FoodSearchResponseSchema = z.object({
  query: z.string().min(1).max(120),
  provider: FoodDbSource,
  items: z.array(NormalizedFoodItemSchema).max(30),
});
export type FoodSearchResponse = z.infer<typeof FoodSearchResponseSchema>;

export const FoodBarcodeResponseSchema = z.object({
  barcode: z.string().min(6).max(32),
  found: z.boolean(),
  item: NormalizedFoodItemSchema.nullable(),
});
export type FoodBarcodeResponse = z.infer<typeof FoodBarcodeResponseSchema>;
