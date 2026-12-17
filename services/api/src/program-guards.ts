/**
 * D-60: deterministic limits on AI-proposed sessions (NSOD-side; the model's choice never bypasses them).
 * 1. No doubled movements: most patterns get one exercise per session (pull-up + lat pulldown is the
 *    same vertical pull). Pairs that are normal programming stay allowed: flat + incline press,
 *    squat + leg press, two hinges.
 * 2. Exercise count fits the session length (about 9 min per exercise including rest).
 */
import { EXERCISE_BY_ID } from "./catalog";

const MAX_PER_PATTERN: Record<string, number> = { horizontalPush: 2, squat: 2, hinge: 2 };

export function maxExercisesFor(sessionLengthMin: number): number {
  if (sessionLengthMin <= 30) return 4;
  if (sessionLengthMin <= 45) return 5;
  if (sessionLengthMin <= 60) return 6;
  if (sessionLengthMin <= 75) return 7;
  return 8;
}

export interface GuardBlock {
  block: number;
  exerciseIds: string[];
}

/** Returns the session's blocks with duplicates removed and the total capped, keeping the AI's order. */
export function guardSession(blocks: GuardBlock[], sessionLengthMin: number): GuardBlock[] {
  const perPattern = new Map<string, number>();
  const seen = new Set<string>();
  const kept = blocks.map((blk) => ({
    block: blk.block,
    exerciseIds: blk.exerciseIds.filter((id) => {
      if (seen.has(id)) return false;
      const pattern = EXERCISE_BY_ID.get(id)?.pattern ?? id;
      const count = perPattern.get(pattern) ?? 0;
      if (count >= (MAX_PER_PATTERN[pattern] ?? 1)) return false;
      perPattern.set(pattern, count + 1);
      seen.add(id);
      return true;
    }),
  }));

  // Trim from the end (finishers first, then accessories); block 1 keeps at least one lift.
  let over = kept.reduce((n, b) => n + b.exerciseIds.length, 0) - maxExercisesFor(sessionLengthMin);
  for (let i = kept.length - 1; i >= 0 && over > 0; i--) {
    const blk = kept[i];
    if (!blk) continue;
    const floor = blk.block === 1 ? 1 : 0;
    while (blk.exerciseIds.length > floor && over > 0) {
      blk.exerciseIds.pop();
      over--;
    }
  }
  return kept.filter((b) => b.exerciseIds.length > 0);
}
