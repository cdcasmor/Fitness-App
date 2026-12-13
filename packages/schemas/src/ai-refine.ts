import { z } from "zod";

const RefineEquipment = z.enum(["barbell", "dumbbell", "machine", "cable", "bodyweight"]);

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

export const RefineProgramSlotSchema = z.object({
  sessionIndex: z.number().int().min(0),
  order: z.number().int().min(0),
  block: z.union([z.literal(1), z.literal(2), z.literal(3)]),
  exerciseId: z.string().min(1),
  sets: z.number().int().min(1).max(6),
  loadKg: z.number().min(0),
  equipment: RefineEquipment,
});

export const RefineRequestSchema = z.object({
  text: z.string().min(2).max(500),
  slots: z.array(RefineProgramSlotSchema).min(1).max(60),
  ownedEquipment: z.array(RefineEquipment).min(1),
  recentAvgRpe: z.number().min(1).max(10).optional(),
});

export const RefineDiffItemSchema = z.object({
  sessionIndex: z.number().int().min(0),
  order: z.number().int().min(0),
  exerciseId: z.string().min(1),
  newExerciseId: z.string().min(1),
  setsBefore: z.number().int().min(1),
  setsAfter: z.number().int().min(1),
  loadBeforeKg: z.number().min(0),
  loadAfterKg: z.number().min(0),
  summary: z.string().min(1),
});

export const RefineResponseSchema = z.object({
  intent: RefineIntent,
  status: z.enum(["ready", "clarify"]),
  safetyNotice: z.string().nullable(),
  clarifyingChips: z.array(z.string()),
  diffs: z.array(RefineDiffItemSchema),
});

export type RefineIntent = z.infer<typeof RefineIntent>;
export type RefineProgramSlot = z.infer<typeof RefineProgramSlotSchema>;
export type RefineRequest = z.infer<typeof RefineRequestSchema>;
export type RefineDiffItem = z.infer<typeof RefineDiffItemSchema>;
export type RefineResponse = z.infer<typeof RefineResponseSchema>;
