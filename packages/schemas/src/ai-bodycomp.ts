import { z } from "zod";

export const ScanModality = z.enum(["inbody", "dexa", "other"]);

export const BodyCompHistoryPointSchema = z.object({
  date: z.string().min(8),
  bfPct: z.number().min(3).max(65),
  isScanAnchor: z.boolean().default(false),
});

export const BodyCompPhotoRequestSchema = z.object({
  frontSignedUrl: z.string().url(),
  sideSignedUrl: z.string().url(),
  backSignedUrl: z.string().url(),
  baselineBfPct: z.number().min(3).max(65).nullable().optional(),
  weightChange14dKg: z.number().min(-20).max(20).default(0),
  history: z.array(BodyCompHistoryPointSchema).max(60).default([]),
});

export const BodyCompRawEstimateSchema = z.object({
  estimated_bf: z.number().min(3).max(65),
  confidence_score: z.number().min(0).max(1),
  notes: z.string().max(400),
});

export const BodyCompPhotoResponseSchema = z.object({
  rawBfPct: z.number(),
  cappedBfPct: z.number(),
  smoothedBfPct: z.number(),
  confidenceScore: z.number().min(0).max(1),
  notes: z.string(),
  clampedToCap: z.boolean(),
});

export const ScanExtractRequestSchema = z.object({
  signedImageUrl: z.string().url(),
  modality: ScanModality.default("inbody"),
});

export const ScanExtractResponseSchema = z.object({
  modality: ScanModality,
  weightKg: z.number().min(20).max(300).nullable(),
  bodyFatPct: z.number().min(3).max(65).nullable(),
  skeletalMuscleMassKg: z.number().min(5).max(150).nullable(),
  leanBodyMassKg: z.number().min(10).max(200).nullable(),
  visceralFatLevel: z.number().min(0).max(60).nullable(),
  confidenceScore: z.number().min(0).max(1),
  notes: z.string().max(400),
});

export type BodyCompHistoryPoint = z.infer<typeof BodyCompHistoryPointSchema>;
export type BodyCompPhotoRequest = z.infer<typeof BodyCompPhotoRequestSchema>;
export type BodyCompRawEstimate = z.infer<typeof BodyCompRawEstimateSchema>;
export type BodyCompPhotoResponse = z.infer<typeof BodyCompPhotoResponseSchema>;
export type ScanExtractRequest = z.infer<typeof ScanExtractRequestSchema>;
export type ScanExtractResponse = z.infer<typeof ScanExtractResponseSchema>;
