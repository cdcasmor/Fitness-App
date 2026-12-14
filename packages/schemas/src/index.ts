/**
 * MONOLITH shared data contracts (D-18).
 * Defined once here in Zod; JSON Schema and Swift Codable types are generated from these.
 * Units are SI (kg, cm). See docs/04_DATA_MODEL.md.
 */
import { z } from "zod";
import { Block, Equipment, Experience } from "./primitives";

export { Block, Equipment, Experience };

export const NsodRule = z.enum([
  "DELOAD_WEEK",
  "AUTOREG_HOLD",
  "MICRO_DELOAD",
  "REP",
  "LOAD",
  "READINESS_DELOAD",
  "REFINE",
]);

/** Last performance of one exercise, the NSOD input (docs/05 §1). */
export const LastExercisePerformance = z.object({
  exerciseId: z.string(),
  sets: z.number().int().min(1),
  reps: z.number().int().min(0),
  loadKg: z.number().min(0),
  avgRpe: z.number().min(1).max(10),
  repMin: z.number().int().min(1),
  repMax: z.number().int().min(1),
  rpeTarget: z.number().min(1).max(10),
  block: Block,
  equipment: Equipment,
});

export const NsodContext = z.object({
  experience: Experience,
  weekInMeso: z.number().int().min(1).max(6),
  isDeloadWeek: z.boolean(),
  rfZ: z.number().optional(),
  /** Last session of this exercise was also too hard (beginner hold rule, D-31). */
  prevTooHard: z.boolean().default(false),
});

/** NSOD output: every number the app shows comes from here (D-04). */
export const NextTarget = z.object({
  sets: z.number().int().min(1),
  repsMin: z.number().int().min(1),
  repsMax: z.number().int().min(1),
  repsTarget: z.number().int().min(1),
  loadKg: z.number().min(0),
  rpeTarget: z.number().min(1).max(10),
  isDeload: z.boolean(),
  rule: NsodRule,
  reason: z.string().min(1),
});

export type LastExercisePerformance = z.infer<typeof LastExercisePerformance>;
export type NsodContext = z.infer<typeof NsodContext>;
export type NextTarget = z.infer<typeof NextTarget>;

export * from "./ai-bodycomp";
export * from "./ai-food";
export * from "./ai-import";
export * from "./ai-insights";
export * from "./ai-program";
export * from "./ai-refine";
export * from "./food-db";
