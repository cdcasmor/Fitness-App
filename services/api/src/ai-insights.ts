/**
 * POST /v1/ai/insights (F-20): computes deterministic weekly training/nutrition summary metrics
 * from the athlete's logged data and asks Gemini Fast tier ONLY for concise narrative copy.
 */
import {
  type WeeklyInsightsRequest,
  WeeklyInsightsRequestSchema,
  WeeklyInsightsResponseSchema,
} from "@monolith/schemas";
import type { Context } from "hono";
import { meterOf } from "./ai-gate";
import { callGeminiStructured } from "./gemini";
import type { AppEnv } from "./index";
import { PROMPTS } from "./prompts";

/** Pure deterministic metrics calculation from logged weekly totals. */
export function computeWeeklyMetrics(req: WeeklyInsightsRequest) {
  const adherencePct = Math.min(
    200,
    Math.round((req.sessionsCompleted / req.sessionsPlanned) * 100),
  );
  const volumeDeltaPct =
    req.priorVolumeKg > 0
      ? Math.round(((req.totalVolumeKg - req.priorVolumeKg) / req.priorVolumeKg) * 1000) / 10
      : null;
  const nutritionConsistencyPct = Math.round((req.nutritionOnTargetDays / 7) * 100);
  const roundedVolume = Math.round(req.totalVolumeKg);
  const roundedRpe = req.averageRpe !== null ? Math.round(req.averageRpe * 10) / 10 : null;

  return {
    sessionsCompleted: req.sessionsCompleted,
    sessionsPlanned: req.sessionsPlanned,
    adherencePct,
    totalVolumeKg: roundedVolume,
    volumeDeltaPct,
    averageRpe: roundedRpe,
    nutritionOnTargetDays: req.nutritionOnTargetDays,
    nutritionLoggedDays: req.nutritionLoggedDays,
    nutritionConsistencyPct,
    prs: req.prs,
    hardSets: req.hardSets,
    hardSetsDelta: req.priorHardSets === null ? null : req.hardSets - req.priorHardSets,
    liftsImproved: Math.min(req.liftsImproved, req.liftsCompared),
    liftsCompared: req.liftsCompared,
  };
}

export async function handleAiInsights(c: Context<AppEnv>) {
  // Auth + per-user rate limit are enforced by requireUser middleware (SEC1).
  const rawBody = await c.req.json().catch(() => null);
  const parsedReq = WeeklyInsightsRequestSchema.safeParse(rawBody);
  if (!parsedReq.success) {
    return c.json({ error: "invalid_request" }, 400);
  }

  const req = parsedReq.data;
  const metrics = computeWeeklyMetrics(req);
  // Tonnage stays in the response for older apps but is kept out of the coach's copy (owner, 22 Dec):
  // the review talks about hard sets and which lifts moved.
  // Comparisons without anything to compare with ("+62 hard sets", "0 of 0 lifts") are left out too.
  const {
    totalVolumeKg: _volume,
    volumeDeltaPct: _volumeDelta,
    hardSetsDelta,
    liftsImproved,
    liftsCompared,
    ...baseMetrics
  } = metrics;
  const coachMetrics = {
    ...baseMetrics,
    ...(hardSetsDelta !== null && req.priorHardSets ? { hardSetsDelta } : {}),
    ...(liftsCompared > 0 ? { liftsImproved, liftsCompared } : {}),
  };
  const promptData = JSON.stringify({
    weekLabel: req.weekLabel,
    metrics: coachMetrics,
    avgKcal: Math.round(req.avgKcal),
    kcalTarget: Math.round(req.kcalTarget),
    avgProteinG: Math.round(req.avgProteinG),
    proteinTargetG: Math.round(req.proteinTargetG),
  });

  const ai = await callGeminiStructured({
    env: c.env,
    meter: meterOf(c),
    route: "POST /v1/ai/insights",
    tier: "fast",
    prompt: PROMPTS.weeklyInsights,
    parts: [{ text: `WEEKLY_STATS_JSON:\n${promptData}` }],
    clientTimeoutHeader: c.req.header("X-Client-Timeout"),
    defaultBudgetMs: 60_000,
  });

  if (!ai.ok) {
    return c.json(
      {
        error: ai.error,
        ...(ai.retryAfterS ? { retryAfterS: ai.retryAfterS } : {}),
        requestId: ai.requestId,
      },
      ai.status,
    );
  }

  const payload = WeeklyInsightsResponseSchema.parse({
    weekLabel: req.weekLabel,
    metrics,
    narrative: ai.data,
  });
  return c.json(payload, 200);
}
