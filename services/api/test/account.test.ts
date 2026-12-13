import { afterEach, describe, expect, it, vi } from "vitest";
import app from "../src/index";

const baseEnv = {
  ENVIRONMENT: "test",
  SUPABASE_URL: "https://example.supabase.co",
  SUPABASE_SERVICE_ROLE_KEY: "test-service-role-key",
};

describe("DELETE /v1/account", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("returns 503 when service role env is missing", async () => {
    const res = await app.request("/v1/account", { method: "DELETE" }, { ENVIRONMENT: "test" });
    expect(res.status).toBe(503);
  });

  it("returns 401 without bearer token", async () => {
    const res = await app.request("/v1/account", { method: "DELETE" }, baseEnv);
    expect(res.status).toBe(401);
  });

  it("returns 401 when Supabase rejects the user JWT", async () => {
    vi.stubGlobal(
      "fetch",
      vi
        .fn()
        .mockResolvedValue(new Response(JSON.stringify({ error: "bad_jwt" }), { status: 401 })),
    );
    const res = await app.request(
      "/v1/account",
      { method: "DELETE", headers: { Authorization: "Bearer invalid-token" } },
      baseEnv,
    );
    expect(res.status).toBe(401);
  });

  it("removes user storage objects and deletes auth user", async () => {
    const calls: { url: string; method: string }[] = [];
    vi.stubGlobal(
      "fetch",
      vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
        const url = String(input);
        const method = init?.method ?? "GET";
        calls.push({ url, method });
        if (url.endsWith("/auth/v1/user")) {
          return new Response(JSON.stringify({ id: "test-user-1" }), { status: 200 });
        }
        if (url.endsWith("/storage/v1/object/list/user_media")) {
          return new Response(JSON.stringify([{ name: "front.jpg" }]), { status: 200 });
        }
        if (url.endsWith("/storage/v1/object/user_media")) {
          return new Response(JSON.stringify({}), { status: 200 });
        }
        if (url.endsWith("/auth/v1/admin/users/test-user-1")) {
          return new Response(JSON.stringify({}), { status: 200 });
        }
        return new Response("unexpected", { status: 500 });
      }),
    );

    const res = await app.request(
      "/v1/account",
      { method: "DELETE", headers: { Authorization: "Bearer valid-user-token" } },
      baseEnv,
    );
    expect(res.status).toBe(200);
    const body = (await res.json()) as { deleted: boolean };
    expect(body.deleted).toBe(true);
    expect(calls).toEqual([
      { url: "https://example.supabase.co/auth/v1/user", method: "GET" },
      { url: "https://example.supabase.co/storage/v1/object/list/user_media", method: "POST" },
      { url: "https://example.supabase.co/storage/v1/object/user_media", method: "DELETE" },
      { url: "https://example.supabase.co/auth/v1/admin/users/test-user-1", method: "DELETE" },
    ]);
  });
});
