import { afterEach, describe, expect, it, vi } from "vitest";
import { allowUser } from "../src/auth";
import app from "../src/index";

const env = {
  ENVIRONMENT: "test",
  SUPABASE_URL: "https://example.supabase.co",
  SUPABASE_ANON_KEY: "test-anon-key",
};
const post = (headers: Record<string, string>, e: object = env) =>
  app.request(
    "/v1/ai/refine",
    { method: "POST", headers: { "content-type": "application/json", ...headers }, body: "{}" },
    e,
  );

describe("SEC1 /v1/ai/* auth", () => {
  afterEach(() => vi.unstubAllGlobals());

  it("401 without a bearer token, even with x-user-id", async () => {
    const res = await post({ "x-user-id": "test-user-1" });
    expect(res.status).toBe(401);
  });

  it("401 when Supabase rejects the token", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => new Response("{}", { status: 401 })),
    );
    expect((await post({ Authorization: "Bearer bad" })).status).toBe(401);
  });

  it("503 when auth is not configured (fails closed)", async () => {
    expect((await post({ Authorization: "Bearer t" }, { ENVIRONMENT: "test" })).status).toBe(503);
  });

  it("falls back to the local counter when the shared limiter errors (never fails open)", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => new Response(JSON.stringify({ id: "limiter-user" }), { status: 200 })),
    );
    const broken = { ...env, AI_LIMITER: { limit: async () => Promise.reject(new Error("down")) } };
    const statuses: number[] = [];
    for (let i = 0; i < 11; i++)
      statuses.push((await post({ Authorization: "Bearer good" }, broken)).status);
    expect(statuses.slice(0, 10).every((s) => s === 400)).toBe(true);
    expect(statuses[10]).toBe(429);
  });

  it("passes a verified user through to the route", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 })),
    );
    expect((await post({ Authorization: "Bearer good" })).status).toBe(400);
  });

  it("rate-limits per verified user (10/min, 200/day)", () => {
    const store = new Map<string, number[]>();
    for (let i = 0; i < 10; i++) expect(allowUser("u1", 1_000 + i, store)).toBe(true);
    expect(allowUser("u1", 1_011, store)).toBe(false);
    expect(allowUser("u2", 1_011, store)).toBe(true);
  });
});
