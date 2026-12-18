import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import {
  DELOAD_FACTOR,
  LOAD_STEP,
  nextTarget,
  RPE_CAP,
  roundToIncrement,
  TOO_HARD_FACTOR,
} from "../src/index";

type Input = {
  experience: "beginner" | "intermediate" | "advanced";
  block: 1 | 2 | 3;
  equipment: "barbell" | "dumbbell" | "machine" | "cable" | "bodyweight";
  sets: number;
  reps: number;
  loadKg: number;
  avgRpe: number;
  repMin: number;
  repMax: number;
  rpeTarget: number;
  week: number;
  prevTooHard?: boolean;
};
type Row = {
  id: string;
  input: Input;
  expected: { sets: number; repsTarget: number; loadKg: number; rule: string };
};
const matrix = JSON.parse(
  readFileSync(new URL("../../../test-fixtures/nsod/matrix.v1.json", import.meta.url), "utf8"),
) as { rows: Row[] };

describe("NSOD constants match locked decisions", () => {
  it("D-19 load steps", () => {
    expect(LOAD_STEP).toEqual({ beginner: 0.05, intermediate: 0.025, advanced: 0.0125 });
  });
  it("D-31 too hard is 9.5 in every block, -5%, deload -15%", () => {
    expect(RPE_CAP).toEqual({ 1: 9.5, 2: 9.5, 3: 9.5 });
    expect(TOO_HARD_FACTOR).toBe(0.95);
    expect(DELOAD_FACTOR).toBe(0.85);
  });
  it("rounding survives float noise", () => {
    expect(roundToIncrement(100 * 1.025, 2.5)).toBe(102.5);
    expect(roundToIncrement(10.5, 2)).toBe(10);
  });
});

describe("the owner's matrix (T0.10, D-30/D-31)", () => {
  it.each(matrix.rows)("$id", (row) => {
    const i = row.input;
    const out = nextTarget(
      {
        exerciseId: row.id,
        sets: i.sets,
        reps: i.reps,
        loadKg: i.loadKg,
        avgRpe: i.avgRpe,
        repMin: i.repMin,
        repMax: i.repMax,
        rpeTarget: i.rpeTarget,
        block: i.block,
        equipment: i.equipment,
      },
      {
        experience: i.experience,
        weekInMeso: i.week,
        isDeloadWeek: i.week === 6,
        prevTooHard: i.prevTooHard ?? false,
      },
    );
    expect({
      sets: out.sets,
      repsTarget: out.repsTarget,
      loadKg: out.loadKg,
      rule: out.rule,
    }).toEqual({
      sets: row.expected.sets,
      repsTarget: row.expected.repsTarget,
      loadKg: row.expected.loadKg,
      rule: row.expected.rule,
    });
    expect(out.reason.length).toBeGreaterThan(0);
  });
});
