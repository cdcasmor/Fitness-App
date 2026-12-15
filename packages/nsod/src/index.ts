/**
 * NSOD — Next Session Overload Driver v1 (docs/05_NSOD_ENGINE_SPEC.md §2, D-31).
 * Pure functions only: no I/O, no UI, no AI. Every number the app shows comes from here (D-04).
 */
import type { LastExercisePerformance, NextTarget, NsodContext } from "@monolith/schemas";

/** Equipment rounding increments in kg (docs/05 §2 rule 5). */
export const EQUIPMENT_INCREMENT_KG = {
  barbell: 2.5,
  dumbbell: 2,
  machine: 5,
  cable: 5,
  // Added weight (belt/vest) once bodyweight reps reach BODYWEIGHT_REP_CAP (D-34).
  bodyweight: 2.5,
} as const;

/** Bodyweight moves keep adding reps past the range up to this, then add weight (D-34). */
export const BODYWEIGHT_REP_CAP = 15;

/** Load step per load jump by experience (D-19). */
export const LOAD_STEP = { beginner: 0.05, intermediate: 0.025, advanced: 0.0125 } as const;

/** "Too hard" threshold, same in every block (D-31; accessories are planned at RPE 8-9). */
export const RPE_CAP = { 1: 9.5, 2: 9.5, 3: 9.5 } as const;

/** Too-hard load cut and deload load cut (D-31). */
export const TOO_HARD_FACTOR = 0.95;
export const DELOAD_FACTOR = 0.85;

/** Rounds to the nearest increment, halves up, tolerant of float noise (102.4999… → 102.5). */
export function roundToIncrement(kg: number, inc: number): number {
  if (inc <= 0) return kg;
  const steps = Math.floor(kg / inc + 0.5 + 1e-9);
  return Math.round(steps * inc * 1000) / 1000;
}

type Core = Pick<NextTarget, "sets" | "repsTarget" | "loadKg" | "rule" | "reason"> & {
  isDeload?: boolean;
};

function decide(last: LastExercisePerformance, ctx: NsodContext): Core {
  const inc = EQUIPMENT_INCREMENT_KG[last.equipment];
  const { sets, reps, loadKg, repMin, repMax } = last;

  // 1. Deload week wins over everything.
  if (ctx.isDeloadWeek || ctx.weekInMeso === 6) {
    // Never round a deload up (e.g. 3 kg cable × 0.85 → nearest 5 kg would be 5).
    const kg = Math.min(loadKg, roundToIncrement(loadKg * DELOAD_FACTOR, inc));
    return {
      sets,
      repsTarget: reps,
      loadKg: kg,
      rule: "DELOAD_WEEK",
      isDeload: true,
      reason: `Deload week: same sets and reps, weight ${loadKg} → ${kg} kg (−15%).`,
    };
  }

  // 3. Too hard.
  if (last.avgRpe >= RPE_CAP[last.block]) {
    if (ctx.experience === "beginner" && !ctx.prevTooHard) {
      return {
        sets,
        repsTarget: reps,
        loadKg,
        rule: "AUTOREG_HOLD",
        reason: `Effort ${last.avgRpe} was very high. Repeat this session before changing anything.`,
      };
    }
    const kg = roundToIncrement(loadKg * TOO_HARD_FACTOR, inc);
    if (kg < loadKg) {
      return {
        sets,
        repsTarget: reps,
        loadKg: kg,
        rule: "MICRO_DELOAD",
        reason: `Effort ${last.avgRpe} was too high: weight ${loadKg} → ${kg} kg (−5%).`,
      };
    }
    if (reps > repMin) {
      const r = Math.max(repMin, reps - 2);
      return {
        sets,
        repsTarget: r,
        loadKg,
        rule: "MICRO_DELOAD",
        reason: `Effort ${last.avgRpe} was too high and the weight can't drop that little: ${reps} → ${r} reps.`,
      };
    }
    const down = Math.max(0, roundToIncrement(loadKg - inc, inc));
    return {
      sets,
      repsTarget: reps,
      loadKg: down,
      rule: "MICRO_DELOAD",
      reason: `Effort ${last.avgRpe} was too high at the bottom of the rep range: weight ${loadKg} → ${down} kg.`,
    };
  }

  // 4. Rep-driven.
  if (reps < repMax) {
    return {
      sets,
      repsTarget: reps + 1,
      loadKg,
      rule: "REP",
      reason: `${reps} reps is under the top of the range (${repMax}): add a rep.`,
    };
  }

  // 5. Load-driven. Unweighted bodyweight: more reps up to the cap, then add weight (D-34).
  if (last.equipment === "bodyweight" && loadKg === 0) {
    if (reps < BODYWEIGHT_REP_CAP) {
      return {
        sets,
        repsTarget: reps + 1,
        loadKg,
        rule: "REP",
        reason: `Bodyweight: keep adding reps until ${BODYWEIGHT_REP_CAP}, then add weight.`,
      };
    }
    return {
      sets,
      repsTarget: repMax,
      loadKg: inc,
      rule: "LOAD",
      reason: `${reps} reps reached: add ${inc} kg (belt or vest), reps back to ${repMax}.`,
    };
  }
  let kg = roundToIncrement(loadKg * (1 + LOAD_STEP[ctx.experience]), inc);
  if (kg <= loadKg) kg = roundToIncrement(loadKg + inc, inc);
  const r = Math.max(repMin, reps - 1);
  return {
    sets,
    repsTarget: r,
    loadKg: kg,
    rule: "LOAD",
    reason: `Top of the range: weight ${loadKg} → ${kg} kg, reps ${reps} → ${r}.`,
  };
}

/** Next session's target for one exercise. Sets never change here (D-31; check-ins own sets). */
export function nextTarget(last: LastExercisePerformance, ctx: NsodContext): NextTarget {
  const core = decide(last, ctx);
  return {
    sets: core.sets,
    repsMin: last.repMin,
    repsMax: last.repMax,
    repsTarget: core.repsTarget,
    loadKg: core.loadKg,
    rpeTarget: last.rpeTarget,
    isDeload: core.isDeload ?? false,
    rule: core.rule,
    reason: core.reason,
  };
}
export * from "./readiness";
export * from "./readiness-apply";
