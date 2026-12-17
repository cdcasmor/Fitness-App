import { z } from "zod";
import { Goal, Periodization } from "./ai-program";
import { Block, Equipment, Experience } from "./primitives";

export const ImportMimeType = z.enum(["application/pdf", "image/jpeg", "image/png"]);

export const ProgramImportRequestSchema = z
  .object({
    text: z.string().trim().min(5).max(12000).optional(),
    mediaBase64: z.string().min(16).max(8_000_000).optional(),
    mimeType: ImportMimeType.optional(),
    goal: Goal.default("hypertrophy"),
    experience: Experience.default("intermediate"),
    equipment: z.array(Equipment).min(1).default(["barbell", "dumbbell", "cable", "machine"]),
    /** D-61: exercise catalogue version the app knows; absent = 1. */
    catalogVersion: z.number().int().min(1).max(99).optional(),
  })
  .refine((d) => Boolean(d.text) || (Boolean(d.mediaBase64) && Boolean(d.mimeType)), {
    message: "Provide program text or a PDF/image attachment.",
  });
export type ProgramImportRequest = z.infer<typeof ProgramImportRequestSchema>;

/** Raw Gemini parser output: structure and exercise names/IDs ONLY — NEVER sets/reps/loads/RPE. */
export const ImportedProgramProposalSchema = z.object({
  split: z.string().min(2).max(80),
  rationale: z.string().min(4).max(400),
  sessions: z
    .array(
      z.object({
        label: z.string().min(2).max(40),
        exercises: z
          .array(
            z.object({
              rawName: z.string().min(1).max(120),
              catalogId: z.string().min(1).max(64).nullable().optional(),
              block: Block.default(2),
            }),
          )
          .min(1)
          .max(12),
      }),
    )
    .min(1)
    .max(7),
});
export type ImportedProgramProposal = z.infer<typeof ImportedProgramProposalSchema>;

export const ImportedExerciseSlotSchema = z.object({
  order: z.number().int().min(0),
  block: Block,
  rawName: z.string(),
  exerciseId: z.string().min(1),
  matchedFromCatalog: z.boolean(),
  alternatives: z.array(z.string()).max(4),
  sets: z.number().int().min(1).max(6),
  repMin: z.number().int().min(1).max(30),
  repMax: z.number().int().min(1).max(30),
  repsTarget: z.number().int().min(1).max(30),
  loadKg: z.number().min(0),
  rpeTarget: z.number().min(6).max(9.5),
  reason: z.string(),
});

export const ProgramImportResponseSchema = z.object({
  split: z.string(),
  periodization: Periodization,
  weeks: z.literal(6),
  rationale: z.string(),
  unresolvedCount: z.number().int().min(0),
  sessions: z
    .array(
      z.object({
        sessionIndex: z.number().int().min(0),
        label: z.string(),
        exercises: z.array(ImportedExerciseSlotSchema).min(1),
      }),
    )
    .min(1),
});
export type ProgramImportResponse = z.infer<typeof ProgramImportResponseSchema>;
