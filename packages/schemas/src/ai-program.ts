import { z } from "zod";
import { Block, Equipment, Experience } from "./primitives";

export const Goal = z.enum(["strength", "hypertrophy", "hybrid", "performance"]);
export const Periodization = z.enum(["linear", "double_progression", "undulating"]);

/** The kind of weekly split, so the app can name and explain it without guessing from labels. */
export const SplitType = z.enum([
  "full_body",
  "upper_lower",
  "push_pull_legs",
  "upper_lower_ppl",
  "body_part",
  "hybrid",
  "other",
]);

/** 2–4 short sentences that tie the program to this lifter's own answers (shown on the program overview). */
export const WhyItFits = z
  .array(
    z
      .string()
      .min(20)
      .max(220)
      .describe(
        "One sentence to the lifter ('you'), linking a choice in this program to one of their answers. No sets, reps, loads or medical claims.",
      ),
  )
  .min(2)
  .max(4);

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
  splitType: SplitType,
  split: z
    .string()
    .min(1)
    .max(40)
    .describe("Short display name of the split, e.g. 'Upper / Lower'."),
  periodization: Periodization.optional(),
  whyItFits: WhyItFits,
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
  /** program.design 3.0.0+. Absent for imported programs and older Workers. */
  splitType: SplitType.optional(),
  whyItFits: z.array(z.string()).max(4).optional(),
  sessions: z.array(ProgramSessionSchema).min(1).max(6),
});

export type Goal = z.infer<typeof Goal>;
export type Periodization = z.infer<typeof Periodization>;
export type SplitType = z.infer<typeof SplitType>;
export type ProgramRequest = z.infer<typeof ProgramRequestSchema>;
export type ProgramProposal = z.infer<typeof ProgramProposalSchema>;
export type ProgramResponse = z.infer<typeof ProgramSchema>;
