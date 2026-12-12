import { describe, expect, it } from "vitest";
import app from "../src/index";

describe("GET /healthz", () => {
  it("returns ok", async () => {
    const res = await app.request("/healthz", {}, { ENVIRONMENT: "test" });
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ ok: true, service: "monolith-api", env: "test" });
  });
  it("unknown route is 404", async () => {
    const res = await app.request("/nope", {}, { ENVIRONMENT: "test" });
    expect(res.status).toBe(404);
  });
});
