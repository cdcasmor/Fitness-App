import fc from "fast-check";
import { describe, expect, it } from "vitest";
import { nextTarget } from "../src/index";

const equipment = fc.constantFrom("barbell", "dumbbell", "machine", "cable", "bodyweight");
const experience = fc.constantFrom("beginner", "intermediate", "advanced");
const input = fc
  .record({
    sets: fc.integer({ min: 1, max: 6 }),
    repMin: fc.integer({ min: 1, max: 15 }),
    span: fc.integer({ min: 0, max: 8 }),
    loadKg: fc.integer({ min: 0, max: 400 }),
    avgRpe: fc.integer({ min: 10, max: 100 }).map((x) => x / 10),
    block: fc.constantFrom(1, 2, 3) as fc.Arbitrary<1 | 2 | 3>,
    equipment,
    experience,
    week: fc.integer({ min: 1, max: 6 }),
    prevTooHard: fc.boolean(),
  })
  .chain((r) =>
    fc.integer({ min: r.repMin, max: r.repMin + r.span }).map((reps) => ({ ...r, reps })),
  );

type Input = typeof input extends fc.Arbitrary<infer T> ? T : never;

function run(r: Input) {
  return nextTarget(
    {
      exerciseId: "p",
      sets: r.sets,
      reps: r.reps,
      loadKg: r.loadKg,
      avgRpe: r.avgRpe,
      repMin: r.repMin,
      repMax: r.repMin + r.span,
      rpeTarget: 8.5,
      block: r.block,
      equipment: r.equipment as "barbell",
    },
    {
      experience: r.experience as "beginner",
      weekInMeso: r.week,
      isDeloadWeek: r.week === 6,
      prevTooHard: r.prevTooHard,
    },
  );
}

describe("NSOD properties (docs/05 §5)", () => {
  it("never changes sets, never negative load, reps stay in range", () => {
    fc.assert(
      fc.property(input, (r) => {
        const o = run(r);
        expect(o.sets).toBe(r.sets);
        expect(o.loadKg).toBeGreaterThanOrEqual(0);
        expect(o.repsTarget).toBeGreaterThanOrEqual(r.repMin);
        const cap =
          r.equipment === "bodyweight" ? Math.max(r.repMin + r.span, 15) : r.repMin + r.span;
        expect(o.repsTarget).toBeLessThanOrEqual(cap);
      }),
    );
  });
  it("deloads and too-hard sessions never increase anything", () => {
    fc.assert(
      fc.property(input, (r) => {
        const o = run(r);
        if (o.rule === "DELOAD_WEEK" || o.rule === "MICRO_DELOAD" || o.rule === "AUTOREG_HOLD") {
          expect(o.loadKg).toBeLessThanOrEqual(r.loadKg);
          expect(o.repsTarget).toBeLessThanOrEqual(r.reps);
        }
      }),
    );
  });
});
