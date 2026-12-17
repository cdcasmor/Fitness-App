import { z } from "zod";
import { Block, Equipment, Experience } from "./primitives";

export const Goal = z.enum(["strength", "hypertrophy", "hybrid", "performance"]);
export const Periodization = z.enum(["linear", "double_progression", "undulating"]);

export const ProgramRequestSchema = z.object({
  goal: Goal,
  experience: Experience,
  daysPerWeek: z.number().int().min(3).max(6),
  equipment: z.array(Equipment).min(1),
  sessionLengthMin: z.number().int().min(25).max(120).default(60),
  limitations: z.string().max(400).optional(),
  /** R4-3: free-text goal ("run a half marathon in May while keeping strength"). Data, never instructions. */
  customGoal: z.string().max(300).optional(),
  /** R4-3: the rest of onboarding, so structure fits the whole person (numbers still come from NSOD). */
  bodyGoal: z.string().max(20).optional(),
  weeklyRatePctBw: z.number().min(-1.5).max(1).optional(),
  activityJob: z.string().max(20).optional(),
  dailySteps: z.number().int().min(0).max(60000).optional(),
  ageYears: z.number().int().min(18).max(100).optional(),
  sex: z.string().max(20).optional(),
  /** D-61: exercise catalogue version the app knows; absent = 1 (installs from before the library). */
  catalogVersion: z.number().int().min(1).max(99).optional(),
});

/** Gemini A1 output: exercise IDs and ordering only. Never sets training numbers (D-04). */
export const ProgramProposalSchema = z.object({
  split: z.string().min(1).max(80),
  periodization: Periodization.optional(),
  rationale: z.string().min(1).max(600),
  sessions: z
    .array(
      z.object({
        label: z.string().min(1).max(40),
        blocks: z
          .array(
            z.object({
              block: Block,
              exerciseIds: z.array(z.string().min(1)).min(1).max(6),
            }),
          )
          .min(1)
          .max(3),
      }),
    )
    .min(1)
    .max(6),
});

export const ProgramExerciseSchema = z.object({
  order: z.number().int().min(0),
  block: Block,
  exerciseId: z.string().min(1),
  sets: z.number().int().min(1).max(5),
  repMin: z.number().int().min(1),
  repMax: z.number().int().min(1),
  repsTarget: z.number().int().min(1),
  loadKg: z.number().min(0),
  rpeTarget: z.number().min(1).max(10),
  reason: z.string().min(1),
});

export const ProgramSessionSchema = z.object({
  sessionIndex: z.number().int().min(0),
  label: z.string().min(1),
  exercises: z.array(ProgramExerciseSchema).min(1),
});

/** Worker A1 output: NSOD-populated 6-week program structure. */
export const ProgramSchema = z.object({
  seed: z.number().int(),
  split: z.string().min(1),
  periodization: Periodization,
  weeks: z.literal(6),
  rationale: z.string().min(1),
  sessions: z.array(ProgramSessionSchema).min(1).max(6),
});

export type Goal = z.infer<typeof Goal>;
export type Periodization = z.infer<typeof Periodization>;
export type ProgramRequest = z.infer<typeof ProgramRequestSchema>;
export type ProgramProposal = z.infer<typeof ProgramProposalSchema>;
export type ProgramResponse = z.infer<typeof ProgramSchema>;
