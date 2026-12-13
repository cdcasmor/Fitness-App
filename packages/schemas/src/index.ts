/**
 * MONOLITH shared data contracts (D-18).
 * Defined once here in Zod; JSON Schema and Swift Codable types are generated from these.
 * Units are SI (kg, cm). See docs/04_DATA_MODEL.md.
 */
import { z } from "zod";

export const Experience = z.enum(["beginner", "intermediate", "advanced"]);
export const Equipment = z.enum(["barbell", "dumbbell", "machine", "cable", "bodyweight"]);
export const Block = z.union([z.literal(1), z.literal(2), z.literal(3)]);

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

/** Gemini A2 output, validated before NSOD applies it (docs/06). */
export const RefineIntent = z.object({
  scope: z.enum(["program", "session", "exercise"]),
  targets: z.array(z.string()).min(1),
  action: z.enum([
    "reduce_volume",
    "increase_volume",
    "reduce_load",
    "swap",
    "add_focus",
    "add_modality",
  ]),
  magnitude: z.union([z.literal(1), z.literal(2), z.literal(3)]),
  constraints: z.array(z.string()),
  safety_flag: z.enum(["none", "pain", "injury"]),
  confidence: z.number().min(0).max(1),
});

export type LastExercisePerformance = z.infer<typeof LastExercisePerformance>;
export type NsodContext = z.infer<typeof NsodContext>;
export type NextTarget = z.infer<typeof NextTarget>;
export type RefineIntent = z.infer<typeof RefineIntent>;

export * from "./ai-bodycomp";
