import { readFileSync } from "node:fs";
import fc from "fast-check";
import { describe, expect, it } from "vitest";
import { bandForScore, composite, computeReadiness, type SignalKey } from "../src/readiness";

type Row = {
  id: string;
  z: Partial<Record<SignalKey, number>>;
  opts: { healthDenied?: boolean; rpeDays?: number; readinessDays?: number };
  expected: {
    weight: number;
    rfZ: number;
    score: number | null;
    state: string;
    deload: boolean;
    surplus: boolean;
  };
};
const matrix: { rows: Row[] } = JSON.parse(
  readFileSync(new URL("../../../test-fixtures/nsod/readiness.v1.json", import.meta.url), "utf8"),
);
const flat = (n: number, v: number) => Array.from({ length: n }, () => v);
const atMean = { today: 50, baseline: flat(28, 50) };

describe("readiness matrix (D-35)", () => {
  for (const row of matrix.rows) {
    it(row.id, () => {
      const r = composite(row.z, row.opts);
      expect(r.weight).toBeCloseTo(row.expected.weight, 2);
      expect(r.rfZ).toBe(row.expected.rfZ);
      expect(r.score).toBe(row.expected.score);
      expect(r.state).toBe(row.expected.state);
      expect(r.deload).toBe(row.expected.deload);
      expect(r.surplus).toBe(row.expected.surplus);
    });
  }
});

describe("computeReadiness pipeline", () => {
  it("R10 zero-variance HRV baseline uses sd_min 5", () => {
    const r = computeReadiness({
      hrv: { today: 50, baseline: flat(28, 60) },
      rhr: atMean,
      sleep: atMean,
      rpe: atMean,
      load: atMean,
      readinessDays: 60,
    });
    expect(r.z.hrv).toBe(-2);
    expect(r.rfZ).toBe(-0.7);
    expect(r.score).toBe(65);
  });
  it("R05 fewer than 7 baseline days → calibrating", () => {
    const four = { today: 50, baseline: flat(4, 50) };
    expect(
      computeReadiness({ hrv: four, rhr: four, sleep: four, rpe: four, load: four }).state,
    ).toBe("CALIBRATING");
  });
  it("R09 values older than 36 h are ignored", () => {
    const stale = { today: 10, ageHours: 40, baseline: flat(28, 60) };
    const r = computeReadiness({
      hrv: stale,
      rhr: stale,
      sleep: stale,
      rpe: { today: 8, baseline: flat(14, 7) },
    });
    expect(r.z.hrv).toBeUndefined();
    expect(r.state).toBe("CALIBRATING");
  });
  it("R06 denied + < 7 RPE sessions → unavailable", () => {
    expect(
      computeReadiness({ healthDenied: true, rpe: { today: 8, baseline: flat(3, 8) } }).state,
    ).toBe("UNAVAILABLE");
  });
  it("R12 a sedentary day caps load z at +0.5", () => {
    const r = computeReadiness({
      hrv: atMean,
      rhr: atMean,
      sleep: atMean,
      rpe: atMean,
      load: { today: 0, baseline: flat(28, 60) },
      readinessDays: 60,
    });
    expect(r.z.load).toBe(0.5);
    expect(r.score).toBe(76);
  });
  it("D-35 down-only: no surplus in the first 30 days of readiness data", () => {
    const peak = { hrv: 1.4, rhr: 1, sleep: 1.2, rpe: 0.8, load: 0.2 };
    expect(composite(peak, { readinessDays: 29 }).surplus).toBe(false);
    expect(composite(peak, { readinessDays: 30 }).surplus).toBe(true);
    expect(
      composite({ hrv: -3, rhr: -3, sleep: -3, rpe: -3, load: -3 }, { readinessDays: 0 }).deload,
    ).toBe(true);
  });
  it("D-35 band follows the displayed integer", () => {
    expect([
      bandForScore(90),
      bandForScore(89),
      bandForScore(64),
      bandForScore(63),
      bandForScore(54),
      bandForScore(53),
    ]).toEqual(["PEAK", "READY", "READY", "MODERATE", "MODERATE", "RECOVER"]);
  });
});

describe("readiness properties (AC6, AC10)", () => {
  const z = fc.double({ min: -3, max: 3, noNaN: true });
  it("score is an integer in [0, 100] and never NaN", () => {
    fc.assert(
      fc.property(z, z, z, z, z, (hrv, rhr, sleep, rpe, load) => {
        const r = composite({ hrv, rhr, sleep, rpe, load: Math.min(load, 0.5) });
        expect(Number.isInteger(r.score)).toBe(true);
        expect(r.score).toBeGreaterThanOrEqual(0);
        expect(r.score).toBeLessThanOrEqual(100);
      }),
    );
  });
  it("worse HRV, RHR or sleep never raises the score", () => {
    const base = { today: 50, baseline: Array.from({ length: 28 }, (_, i) => 40 + (i % 5) * 5) };
    fc.assert(
      fc.property(fc.double({ min: 0, max: 40, noNaN: true }), (d) => {
        const mk = (h: number, s: number, r: number) =>
          computeReadiness({
            hrv: { ...base, today: h },
            sleep: { ...base, today: s },
            rhr: { ...base, today: r },
            rpe: base,
            load: base,
          }).score ?? 0;
        expect(mk(50 - d, 50, 50)).toBeLessThanOrEqual(mk(50, 50, 50));
        expect(mk(50, 50 - d, 50)).toBeLessThanOrEqual(mk(50, 50, 50));
        expect(mk(50, 50, 50 + d)).toBeLessThanOrEqual(mk(50, 50, 50));
      }),
    );
  });
});

import { applyReadiness } from "../src/readiness-apply";

describe("NSOD v2 readiness effect (AC7)", () => {
  const t = { sets: 3, repsTarget: 8, loadKg: 100, incrementKg: 2.5 };
  it("deload cuts load 15% rounded to the increment, keeps sets and reps", () => {
    expect(applyReadiness(t, { deload: true, surplus: false })).toEqual({
      rule: "READINESS_DELOAD",
      target: { ...t, loadKg: 85 },
    });
    expect(
      applyReadiness({ ...t, loadKg: 62.5 }, { deload: true, surplus: false }).target.loadKg,
    ).toBe(52.5);
  });
  it("surplus adds one set within the cap of 5", () => {
    expect(applyReadiness(t, { deload: false, surplus: true }).target.sets).toBe(4);
    expect(applyReadiness({ ...t, sets: 5 }, { deload: false, surplus: true }).rule).toBe("NONE");
  });
  it("deload week wins; bodyweight unchanged", () => {
    expect(applyReadiness(t, { deload: true, surplus: false }, { deloadWeek: true }).rule).toBe(
      "NONE",
    );
    expect(
      applyReadiness({ ...t, loadKg: 0, incrementKg: 0 }, { deload: true, surplus: false }).target
        .loadKg,
    ).toBe(0);
  });
  it("a readiness deload never increases anything", () => {
    fc.assert(
      fc.property(
        fc.integer({ min: 1, max: 5 }),
        fc.double({ min: 0, max: 300, noNaN: true }),
        fc.constantFrom(2, 2.5, 5),
        (sets, load, inc) => {
          const before = { sets, repsTarget: 8, loadKg: load, incrementKg: inc };
          const after = applyReadiness(before, { deload: true, surplus: true }).target;
          expect(after.loadKg).toBeLessThanOrEqual(load);
          expect(after.sets).toBe(sets);
          expect(after.repsTarget).toBe(8);
        },
      ),
    );
  });
});
