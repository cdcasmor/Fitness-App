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
          return new Response(JSON.stringify([{ name: "front.jpg", id: "obj-1" }]), {
            status: 200,
          });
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

  it("deletes files inside folders, and keeps the account when storage cleanup fails", async () => {
    const deleted: string[][] = [];
    let failDelete = false;
    vi.stubGlobal(
      "fetch",
      vi.fn(async (input: string | URL | Request, init?: RequestInit) => {
        const url = String(input);
        if (url.endsWith("/auth/v1/user"))
          return new Response(JSON.stringify({ id: "test-user-1" }));
        if (url.endsWith("/object/list/user_media")) {
          const { prefix } = JSON.parse(String(init?.body)) as { prefix: string };
          const items =
            prefix === "test-user-1/"
              ? [
                  { name: "scans", id: null },
                  { name: "goal.jpg", id: "a" },
                ]
              : [{ name: "inbody.jpg", id: "b" }];
          return new Response(JSON.stringify(items));
        }
        if (url.endsWith("/object/user_media")) {
          deleted.push((JSON.parse(String(init?.body)) as { prefixes: string[] }).prefixes);
          return new Response("{}", { status: failDelete ? 500 : 200 });
        }
        if (url.includes("/auth/v1/admin/users/")) return new Response("{}");
        return new Response("unexpected", { status: 500 });
      }),
    );
    const del = () =>
      app.request(
        "/v1/account",
        { method: "DELETE", headers: { Authorization: "Bearer t" } },
        baseEnv,
      );
    expect((await del()).status).toBe(200);
    expect(deleted[0]?.sort()).toEqual(["test-user-1/goal.jpg", "test-user-1/scans/inbody.jpg"]);
    failDelete = true;
    const res = await del();
    expect(res.status).toBe(502);
    expect(await res.json()).toMatchObject({ error: "storage_cleanup_failed" });
  });
});
