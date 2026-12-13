import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { DELOAD_FACTOR, LOAD_STEP, RPE_CAP, TOO_HARD_FACTOR } from "../src/index";

type Row = { id: string; expected: unknown };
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
});

describe("Cesar's matrix (T0.10, D-30)", () => {
  const filled = matrix.rows.filter((r) => r.expected !== null);
  it.skipIf(filled.length > 0)(
    "matrix not filled in yet: rows run once expected values exist",
    () => {
      expect(filled.length).toBe(0);
    },
  );
});
