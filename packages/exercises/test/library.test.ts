import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import { swiftSource, tsSource } from "../scripts/build.mjs";

interface Ex {
  id: string;
  name: string;
  pattern: string;
  equipment: string;
  since: number;
  mechanics: string;
  level: string;
  fatigue: number;
  primary: string[];
  avoidWith: string[];
  cue: { setup: string; cues: string[]; mistake: string };
}
const root = new URL("../../../", import.meta.url);
const lib = JSON.parse(
  readFileSync(new URL("packages/exercises/src/library.json", root), "utf8"),
) as {
  version: number;
  patterns: { id: string; label: string }[];
  equipment: string[];
  limitations: string[];
  exercises: Ex[];
};

const LEGACY = [
  "bench_bb",
  "bench_db",
  "incline_db",
  "chest_press_m",
  "pushup",
  "ohp_bb",
  "ohp_db",
  "row_bb",
  "row_cable",
  "row_db",
  "pulldown",
  "pullup",
  "squat_bb",
  "goblet_db",
  "leg_press",
  "deadlift_bb",
  "rdl_bb",
  "rdl_db",
  "split_squat_db",
  "curl_db",
  "curl_cable",
  "pushdown",
  "lateral_db",
  "lateral_cable",
  "calf_m",
];

const CORE = [
  "horizontalPush",
  "verticalPush",
  "horizontalPull",
  "verticalPull",
  "squat",
  "hinge",
  "lunge",
];
const PROFILES: Record<string, string[]> = {
  "full gym": ["barbell", "dumbbell", "machine", "cable", "bodyweight"],
  "dumbbells at home": ["dumbbell", "bodyweight"],
  "bodyweight only": ["bodyweight"],
};

describe("D-61 exercise library", () => {
  it("has unique ids and valid fields", () => {
    const ids = lib.exercises.map((e) => e.id);
    expect(new Set(ids).size).toBe(ids.length);
    const patterns = new Set(lib.patterns.map((p) => p.id));
    for (const e of lib.exercises) {
      expect(e.id, e.id).toMatch(/^[a-z][a-z0-9_]*$/);
      expect(patterns.has(e.pattern), `${e.id} pattern`).toBe(true);
      expect(lib.equipment, `${e.id} equipment`).toContain(e.equipment);
      expect(["compound", "isolation"], e.id).toContain(e.mechanics);
      expect(["beginner", "intermediate", "advanced"], e.id).toContain(e.level);
      expect(e.fatigue, e.id).toBeGreaterThanOrEqual(1);
      expect(e.fatigue, e.id).toBeLessThanOrEqual(3);
      expect(e.primary.length, e.id).toBeGreaterThan(0);
      for (const tag of e.avoidWith) expect(lib.limitations, `${e.id} ${tag}`).toContain(tag);
      expect(e.cue.cues.length, `${e.id} cues`).toBe(3);
      expect(e.since, e.id).toBeLessThanOrEqual(lib.version);
    }
  });

  it("keeps every existing exercise id first, in order, as version 1 (history, PRs and template swaps)", () => {
    expect(lib.exercises.slice(0, LEGACY.length).map((e) => e.id)).toEqual(LEGACY);
    expect(lib.exercises.filter((e) => e.since === 1).map((e) => e.id)).toEqual(LEGACY);
  });

  it("can fill every main movement for every equipment setup", () => {
    for (const [profile, owned] of Object.entries(PROFILES)) {
      for (const pattern of CORE) {
        const options = lib.exercises.filter(
          (e) => e.pattern === pattern && owned.includes(e.equipment),
        );
        expect(options.length, `${pattern} for ${profile}`).toBeGreaterThan(0);
      }
    }
  });

  it("every movement type has at least one exercise", () => {
    for (const p of lib.patterns) {
      expect(
        lib.exercises.some((e) => e.pattern === p.id),
        p.id,
      ).toBe(true);
    }
  });

  it("generated Swift and TypeScript are up to date", () => {
    const swift = readFileSync(
      new URL("apps/ios/Monolith/Domain/ExerciseLibrary.generated.swift", root),
      "utf8",
    );
    const ts = readFileSync(new URL("services/api/src/catalog.generated.ts", root), "utf8");
    expect(swift, "run: pnpm --filter @monolith/exercises build").toBe(swiftSource());
    expect(ts, "run: pnpm --filter @monolith/exercises build").toBe(tsSource());
  });
});
