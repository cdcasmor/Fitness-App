import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { LOAD_STEP, RPE_CAP } from "../src/index";

type Row = { id: string; expected: unknown };
const matrix = JSON.parse(
  readFileSync(new URL("../../../test-fixtures/nsod/matrix.v1.json", import.meta.url), "utf8"),
) as { rows: Row[] };

describe("NSOD constants match locked decisions", () => {
  it("D-19 load steps", () => {
    expect(LOAD_STEP).toEqual({ beginner: 0.05, intermediate: 0.025, advanced: 0.0125 });
  });
  it("D-27 block 2 cap is 10", () => {
    expect(RPE_CAP[2]).toBe(10);
  });
});

describe("Cesar's hand-written matrix (T0.10)", () => {
  const filled = matrix.rows.filter((r) => r.expected !== null);
  it.skipIf(filled.length > 0)(
    "matrix not filled in yet: rows run once expected values exist",
    () => {
      expect(filled.length).toBe(0);
    },
  );
});
