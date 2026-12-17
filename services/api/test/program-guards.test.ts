import { describe, expect, it } from "vitest";
import { guardSession, maxExercisesFor } from "../src/program-guards";

describe("D-60 program guards", () => {
  it("drops a second vertical pull (pull-up + lat pulldown) but keeps everything else", () => {
    const out = guardSession(
      [
        { block: 1, exerciseIds: ["squat_bb", "pullup", "deadlift_bb"] },
        { block: 2, exerciseIds: ["pulldown", "bench_db"] },
      ],
      60,
    );
    expect(out.flatMap((b) => b.exerciseIds)).toEqual([
      "squat_bb",
      "pullup",
      "deadlift_bb",
      "bench_db",
    ]);
  });

  it("allows normal pairs: flat + incline press, squat + leg press", () => {
    const out = guardSession(
      [
        { block: 1, exerciseIds: ["bench_bb", "squat_bb"] },
        { block: 2, exerciseIds: ["incline_db", "leg_press"] },
      ],
      60,
    );
    expect(out.flatMap((b) => b.exerciseIds)).toEqual([
      "bench_bb",
      "squat_bb",
      "incline_db",
      "leg_press",
    ]);
  });

  it("caps the session to its length, trimming finishers first and keeping a main lift", () => {
    const blocks = [
      { block: 1, exerciseIds: ["bench_bb", "row_bb"] },
      { block: 2, exerciseIds: ["incline_db", "pulldown", "lateral_db"] },
      { block: 3, exerciseIds: ["curl_db", "pushdown"] },
    ];
    const out = guardSession(blocks, 45);
    expect(out.flatMap((b) => b.exerciseIds)).toEqual([
      "bench_bb",
      "row_bb",
      "incline_db",
      "pulldown",
      "lateral_db",
    ]);
    const tiny = guardSession(blocks, 25);
    expect(tiny.flatMap((b) => b.exerciseIds).length).toBe(4);
    expect(tiny[0]?.exerciseIds.length).toBeGreaterThan(0);
  });

  it("removes exact repeats and maps length to a count", () => {
    expect(
      guardSession([{ block: 1, exerciseIds: ["squat_bb", "squat_bb"] }], 60)[0]?.exerciseIds,
    ).toEqual(["squat_bb"]);
    expect([30, 45, 60, 75, 120].map(maxExercisesFor)).toEqual([4, 5, 6, 7, 8]);
  });
});
