import { roundToIncrement } from "./index";

/**
 * NSOD v2 (docs/05 §3, D-35/D-42): today's readiness adjusts today's prescription only.
 * Never feeds back into progression. DELOAD_WEEK wins over readiness.
 */
export type TodayTarget = { sets: number; repsTarget: number; loadKg: number; incrementKg: number };
export type ReadinessEffect = {
  rule: "NONE" | "READINESS_DELOAD" | "READINESS_SURPLUS";
  target: TodayTarget;
};

export const READINESS_DELOAD_FACTOR = 0.85;
export const MAX_SETS = 5;

export function applyReadiness(
  t: TodayTarget,
  r: { deload: boolean; surplus: boolean },
  opts: { deloadWeek?: boolean } = {},
): ReadinessEffect {
  if (opts.deloadWeek) return { rule: "NONE", target: t };
  if (r.deload) {
    const loadKg =
      t.loadKg > 0 && t.incrementKg > 0
        ? Math.min(t.loadKg, roundToIncrement(t.loadKg * READINESS_DELOAD_FACTOR, t.incrementKg))
        : t.loadKg;
    return { rule: "READINESS_DELOAD", target: { ...t, loadKg } };
  }
  if (r.surplus && t.sets < MAX_SETS)
    return { rule: "READINESS_SURPLUS", target: { ...t, sets: t.sets + 1 } };
  return { rule: "NONE", target: t };
}
