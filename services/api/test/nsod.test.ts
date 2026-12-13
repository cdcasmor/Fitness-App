import { describe, expect, it } from "vitest";
import app from "../src/index";

const env = { ENVIRONMENT: "test" };
const post = (body: unknown) =>
  app.request(
    "/v1/nsod/next",
    { method: "POST", body: JSON.stringify(body), headers: { "content-type": "application/json" } },
    env,
  );

const last = {
  exerciseId: "bench",
  sets: 3,
  reps: 6,
  loadKg: 100,
  avgRpe: 8,
  repMin: 3,
  repMax: 6,
  rpeTarget: 8.5,
  block: 1,
  equipment: "barbell",
};

describe("POST /v1/nsod/next", () => {
  it("returns NSOD targets", async () => {
    const res = await post({
      context: { experience: "intermediate", weekInMeso: 2, isDeloadWeek: false },
      items: [last],
    });
    expect(res.status).toBe(200);
    const json = (await res.json()) as { targets: { loadKg: number; repsTarget: number }[] };
    expect(json.targets[0]).toMatchObject({ exerciseId: "bench", loadKg: 102.5, repsTarget: 5 });
  });
  it("rejects invalid input", async () => {
    const res = await post({ context: {}, items: [] });
    expect(res.status).toBe(400);
  });
});
