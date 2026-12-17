import { LIBRARY, type LibraryExercise } from "./catalog.generated";

export type CatalogExercise = LibraryExercise;

/** The full exercise library (D-61), generated from packages/exercises/src/library.json. */
export const EXERCISE_CATALOG: readonly CatalogExercise[] = LIBRARY;

export const EXERCISE_BY_ID = new Map(EXERCISE_CATALOG.map((e) => [e.id, e]));

/**
 * Exercises an app knows. Apps send `catalogVersion`; installs from before D-61 send none and know version 1,
 * so the AI never proposes an exercise their app can't show.
 */
export function catalogFor(version?: number): readonly CatalogExercise[] {
  const v = version ?? 1;
  return EXERCISE_CATALOG.filter((e) => e.since <= v);
}
