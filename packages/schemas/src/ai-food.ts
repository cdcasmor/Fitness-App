import { z } from "zod";

export const FoodAnalyzeRequestSchema = z
  .object({
    text: z.string().trim().min(2).max(500).optional(),
    signedImageUrl: z.string().url().optional(),
    units: z.enum(["metric", "imperial"]).default("metric"),
  })
  .refine((v) => Boolean(v.text || v.signedImageUrl), {
    message: "Provide meal text or a signedImageUrl",
  });

export const FoodAnalyzedItemSchema = z.object({
  name: z.string().min(1).max(120),
  grams: z.number().min(0).max(5000),
  kcal: z.number().int().min(0).max(10000),
  protein: z.number().min(0).max(1000),
  carbs: z.number().min(0).max(1000),
  fat: z.number().min(0).max(1000),
});

export const FoodAnalyzeResponseSchema = z.object({
  items: z.array(FoodAnalyzedItemSchema).min(1).max(20),
  kcal: z.number().int().min(0),
  protein: z.number().min(0),
  carbs: z.number().min(0),
  fat: z.number().min(0),
  confidence: z.number().min(0).max(1),
  questions: z.array(z.string()).default([]),
});

export type FoodAnalyzeRequest = z.infer<typeof FoodAnalyzeRequestSchema>;
export type FoodAnalyzedItem = z.infer<typeof FoodAnalyzedItemSchema>;
export type FoodAnalyzeResponse = z.infer<typeof FoodAnalyzeResponseSchema>;
