/**
 * NSOD — Next Session Overload Driver (docs/05_NSOD_ENGINE_SPEC.md).
 * Pure functions only: no I/O, no UI, no AI. Implemented in M3 by the builder agent
 * against Cesar's hand-written matrix in test-fixtures/nsod/matrix.v1.json.
 */
import type { LastExercisePerformance, NextTarget, NsodContext } from "@monolith/schemas";

/** Equipment rounding increments in kg (docs/05 §2 rule 5). */
export const EQUIPMENT_INCREMENT_KG = {
  barbell: 2.5,
  dumbbell: 2,
  machine: 5,
  cable: 5,
  bodyweight: 0,
} as const;

/** Load step per load jump by experience (D-19). */
export const LOAD_STEP = { beginner: 0.05, intermediate: 0.025, advanced: 0.0125 } as const;

/** "Too hard" threshold, same in every block (D-31; accessories are planned at RPE 8-9). */
export const RPE_CAP = { 1: 9.5, 2: 9.5, 3: 9.5 } as const;

/** Too-hard load cut and deload load cut (D-31). */
export const TOO_HARD_FACTOR = 0.95;
export const DELOAD_FACTOR = 0.85;

export function nextTarget(_last: LastExercisePerformance, _ctx: NsodContext): NextTarget {
  throw new Error("NSOD v1 not implemented yet (M3). Write the matrix first (T0.10).");
}
