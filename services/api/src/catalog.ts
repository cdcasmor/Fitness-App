import type { Equipment } from "@monolith/schemas";

export interface CatalogExercise {
  id: string;
  name: string;
  pattern: string;
  equipment: Equipment;
}

/** Shared exercise catalogue IDs matching apps/ios/Monolith/Domain/ExerciseCatalog.swift. */
export const EXERCISE_CATALOG: readonly CatalogExercise[] = [
  { id: "bench_bb", name: "Barbell Bench Press", pattern: "horizontalPush", equipment: "barbell" },
  {
    id: "bench_db",
    name: "Dumbbell Bench Press",
    pattern: "horizontalPush",
    equipment: "dumbbell",
  },
  {
    id: "incline_db",
    name: "Incline Dumbbell Press",
    pattern: "horizontalPush",
    equipment: "dumbbell",
  },
  {
    id: "chest_press_m",
    name: "Machine Chest Press",
    pattern: "horizontalPush",
    equipment: "machine",
  },
  { id: "pushup", name: "Push-Up", pattern: "horizontalPush", equipment: "bodyweight" },
  { id: "ohp_bb", name: "Overhead Press", pattern: "verticalPush", equipment: "barbell" },
  { id: "ohp_db", name: "Seated Dumbbell Press", pattern: "verticalPush", equipment: "dumbbell" },
  { id: "row_bb", name: "Barbell Row", pattern: "horizontalPull", equipment: "barbell" },
  { id: "row_cable", name: "Seated Cable Row", pattern: "horizontalPull", equipment: "cable" },
  { id: "row_db", name: "One-Arm Dumbbell Row", pattern: "horizontalPull", equipment: "dumbbell" },
  { id: "pulldown", name: "Lat Pulldown", pattern: "verticalPull", equipment: "cable" },
  { id: "pullup", name: "Pull-Up", pattern: "verticalPull", equipment: "bodyweight" },
  { id: "squat_bb", name: "Back Squat", pattern: "squat", equipment: "barbell" },
  { id: "goblet_db", name: "Goblet Squat", pattern: "squat", equipment: "dumbbell" },
  { id: "leg_press", name: "Leg Press", pattern: "squat", equipment: "machine" },
  { id: "deadlift_bb", name: "Deadlift", pattern: "hinge", equipment: "barbell" },
  { id: "rdl_bb", name: "Romanian Deadlift", pattern: "hinge", equipment: "barbell" },
  { id: "rdl_db", name: "Dumbbell RDL", pattern: "hinge", equipment: "dumbbell" },
  { id: "split_squat_db", name: "Dumbbell Split Squat", pattern: "lunge", equipment: "dumbbell" },
  { id: "curl_db", name: "Dumbbell Curl", pattern: "elbowFlexion", equipment: "dumbbell" },
  { id: "curl_cable", name: "Cable Curl", pattern: "elbowFlexion", equipment: "cable" },
  { id: "pushdown", name: "Cable Pushdown", pattern: "elbowExtension", equipment: "cable" },
  {
    id: "lateral_db",
    name: "Dumbbell Lateral Raise",
    pattern: "lateralRaise",
    equipment: "dumbbell",
  },
  { id: "lateral_cable", name: "Cable Lateral Raise", pattern: "lateralRaise", equipment: "cable" },
  { id: "calf_m", name: "Machine Calf Raise", pattern: "calf", equipment: "machine" },
] as const;

export const EXERCISE_BY_ID = new Map(EXERCISE_CATALOG.map((e) => [e.id, e]));
