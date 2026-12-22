import { z } from "zod";

export const WeeklyPrSchema = z.object({
  exerciseId: z.string().min(1).max(64),
  name: z.string().min(1).max(120),
  e1rmKg: z.number().min(0).max(1000),
  /** Change vs the last earlier session with this lift (kg e1RM); null the first time. */
  changeKg: z.number().min(-1000).max(1000).nullable().default(null),
});
export type WeeklyPr = z.infer<typeof WeeklyPrSchema>;

/** Deterministic weekly metrics computed from logged workouts and food entries (F-20). */
export const WeeklyInsightsRequestSchema = z.object({
  weekLabel: z.string().min(1).max(64),
  sessionsCompleted: z.number().int().min(0).max(21),
  sessionsPlanned: z.number().int().min(1).max(7),
  totalVolumeKg: z.number().min(0),
  priorVolumeKg: z.number().min(0),
  averageRpe: z.number().min(1).max(10).nullable().default(null),
  nutritionOnTargetDays: z.number().int().min(0).max(7),
  nutritionLoggedDays: z.number().int().min(0).max(7),
  avgKcal: z.number().min(0).default(0),
  kcalTarget: z.number().min(0).default(0),
  avgProteinG: z.number().min(0).default(0),
  proteinTargetG: z.number().min(0).default(0),
  prs: z.array(WeeklyPrSchema).max(10).default([]),
  /** Sets at RPE 7+ this week / the week before (null when there was no session). */
  hardSets: z.number().int().min(0).max(500).default(0),
  priorHardSets: z.number().int().min(0).max(500).nullable().default(null),
  /** Lifts that beat their previous best e1RM, out of lifts done before. */
  liftsImproved: z.number().int().min(0).max(100).default(0),
  liftsCompared: z.number().int().min(0).max(100).default(0),
});
export type WeeklyInsightsRequest = z.infer<typeof WeeklyInsightsRequestSchema>;

/** Narrative-only Gemini output: Gemini NEVER invents or recalculates training/nutrition numbers. */
export const WeeklyInsightsNarrativeSchema = z.object({
  headline: z.string().min(3).max(120),
  summary: z.string().min(10).max(600),
  highlights: z.array(z.string().min(3).max(180)).min(1).max(4),
  focusNextWeek: z.string().min(5).max(240),
});
export type WeeklyInsightsNarrative = z.infer<typeof WeeklyInsightsNarrativeSchema>;

export const WeeklyInsightsMetricsSchema = z.object({
  sessionsCompleted: z.number().int().min(0),
  sessionsPlanned: z.number().int().min(1),
  adherencePct: z.number().int().min(0).max(200),
  totalVolumeKg: z.number().min(0),
  volumeDeltaPct: z.number().nullable(),
  averageRpe: z.number().nullable(),
  nutritionOnTargetDays: z.number().int().min(0).max(7),
  nutritionLoggedDays: z.number().int().min(0).max(7),
  nutritionConsistencyPct: z.number().int().min(0).max(100),
  prs: z.array(WeeklyPrSchema),
  hardSets: z.number().int().min(0),
  hardSetsDelta: z.number().int().nullable(),
  liftsImproved: z.number().int().min(0),
  liftsCompared: z.number().int().min(0),
});

export const WeeklyInsightsResponseSchema = z.object({
  weekLabel: z.string(),
  metrics: WeeklyInsightsMetricsSchema,
  narrative: WeeklyInsightsNarrativeSchema,
});
export type WeeklyInsightsResponse = z.infer<typeof WeeklyInsightsResponseSchema>;
