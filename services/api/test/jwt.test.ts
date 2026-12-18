import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { resetJwksCache, verifyLocally } from "../src/jwt";

const SUPA = "https://staging.supabase.co";
const enc = (o: unknown) =>
  btoa(JSON.stringify(o)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const b64url = (b: ArrayBuffer) =>
  btoa(String.fromCharCode(...new Uint8Array(b)))
    .replace(/\+/g, "-")
    .replace(/\//g, "_")
    .replace(/=+$/, "");

let keys: CryptoKeyPair;
let jwk: JsonWebKey;

async function sign(claims: Record<string, unknown>, kid = "k1", key = keys.privateKey) {
  const head = enc({ alg: "ES256", kid, typ: "JWT" });
  const body = enc(claims);
  const sig = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    key,
    new TextEncoder().encode(`${head}.${body}`),
  );
  return `${head}.${body}.${b64url(sig)}`;
}
const good = (extra: Record<string, unknown> = {}) => ({
  sub: "test-user-1",
  aud: "authenticated",
  iss: `${SUPA}/auth/v1`,
  exp: Math.floor(Date.now() / 1000) + 600,
  ...extra,
});

beforeEach(async () => {
  resetJwksCache();
  keys = (await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, [
    "sign",
    "verify",
  ])) as CryptoKeyPair;
  jwk = {
    ...(await crypto.subtle.exportKey("jwk", keys.publicKey)),
    kid: "k1",
    alg: "ES256",
  } as JsonWebKey;
  vi.stubGlobal(
    "fetch",
    vi.fn(async () => new Response(JSON.stringify({ keys: [jwk] }), { status: 200 })),
  );
});
afterEach(() => vi.unstubAllGlobals());

describe("local token check (audit 18 Dec)", () => {
  it("accepts a valid ES256 token and returns its user", async () => {
    expect(await verifyLocally(SUPA, await sign(good()))).toBe("test-user-1");
  });

  it("rejects a bad signature, an expired token, a wrong issuer or audience", async () => {
    const other = (await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, [
      "sign",
    ])) as CryptoKeyPair;
    expect(await verifyLocally(SUPA, await sign(good(), "k1", other.privateKey))).toBeNull();
    expect(await verifyLocally(SUPA, await sign(good({ exp: 1 })))).toBeNull();
    expect(
      await verifyLocally(SUPA, await sign(good({ iss: "https://evil.example/auth/v1" }))),
    ).toBeNull();
    expect(await verifyLocally(SUPA, await sign(good({ aud: "anon" })))).toBeNull();
  });

  it("defers to Supabase for legacy, unknown-key or malformed tokens", async () => {
    expect(
      await verifyLocally(SUPA, `${enc({ alg: "HS256" })}.${enc(good())}.sig`),
    ).toBeUndefined();
    expect(await verifyLocally(SUPA, await sign(good(), "unknown-kid"))).toBeUndefined();
    expect(await verifyLocally(SUPA, "not-a-jwt")).toBeUndefined();
  });

  it("caches the signing keys", async () => {
    await verifyLocally(SUPA, await sign(good()));
    await verifyLocally(SUPA, await sign(good()));
    expect(vi.mocked(fetch)).toHaveBeenCalledTimes(1);
  });
});
