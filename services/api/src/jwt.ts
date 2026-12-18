/**
 * Local check of Supabase access tokens (audit 18 Dec): verifies the signature against the project's
 * published signing keys (JWKS, cached 10 min) instead of asking Supabase on every request.
 *
 * Returns the user id for a valid token, `null` for a token that is definitely invalid (bad signature,
 * expired, wrong issuer/audience), and `undefined` when it can't decide locally (legacy shared-secret
 * tokens, unknown key id, keys unreachable) so the caller falls back to Supabase's /auth/v1/user.
 * Trade-off: a signed-out token stays usable until it expires (Supabase default 1 hour).
 */

type Jwk = JsonWebKey & { kid?: string; alg?: string };

const JWKS_TTL_MS = 10 * 60_000;
let cache: { url: string; at: number; keys: Jwk[] } | null = null;

function b64urlToBytes(s: string): Uint8Array<ArrayBuffer> {
  const b64 = s.replace(/-/g, "+").replace(/_/g, "/") + "===".slice((s.length + 3) % 4);
  const bin = atob(b64);
  const out = new Uint8Array(new ArrayBuffer(bin.length));
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

function decodeJson(part: string): Record<string, unknown> | null {
  try {
    return JSON.parse(new TextDecoder().decode(b64urlToBytes(part))) as Record<string, unknown>;
  } catch {
    return null;
  }
}

async function signingKeys(supabaseUrl: string, now: number): Promise<Jwk[] | null> {
  const url = `${supabaseUrl}/auth/v1/.well-known/jwks.json`;
  if (cache && cache.url === url && now - cache.at < JWKS_TTL_MS) return cache.keys;
  const res = await fetch(url).catch(() => null);
  if (!res?.ok) return null;
  const body = (await res.json().catch(() => null)) as { keys?: Jwk[] } | null;
  if (!Array.isArray(body?.keys)) return null;
  cache = { url, at: now, keys: body.keys };
  return body.keys;
}

const ALGS: Record<
  string,
  { import: EcKeyImportParams | RsaHashedImportParams; verify: EcdsaParams | AlgorithmIdentifier }
> = {
  ES256: {
    import: { name: "ECDSA", namedCurve: "P-256" },
    verify: { name: "ECDSA", hash: "SHA-256" },
  },
  RS256: {
    import: { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    verify: { name: "RSASSA-PKCS1-v1_5" },
  },
};

export async function verifyLocally(
  supabaseUrl: string,
  token: string,
  now = Date.now(),
): Promise<string | null | undefined> {
  const parts = token.split(".");
  if (parts.length !== 3) return undefined;
  const [h, p, s] = parts as [string, string, string];
  const header = decodeJson(h);
  const alg = typeof header?.alg === "string" ? header.alg : "";
  const spec = ALGS[alg];
  if (!header || !spec) return undefined; // HS256 (legacy secret) or unknown: let Supabase decide
  const keys = await signingKeys(supabaseUrl, now);
  const jwk = keys?.find((k) => k.kid === header.kid);
  if (!jwk) return undefined;
  try {
    const key = await crypto.subtle.importKey("jwk", jwk, spec.import, false, ["verify"]);
    const ok = await crypto.subtle.verify(
      spec.verify,
      key,
      b64urlToBytes(s),
      new TextEncoder().encode(`${h}.${p}`),
    );
    if (!ok) return null;
  } catch {
    return undefined;
  }
  const claims = decodeJson(p);
  if (!claims) return null;
  const exp = typeof claims.exp === "number" ? claims.exp : 0;
  if (exp * 1000 <= now) return null;
  if (claims.iss !== `${supabaseUrl}/auth/v1`) return null;
  const aud = claims.aud;
  if (!(aud === "authenticated" || (Array.isArray(aud) && aud.includes("authenticated"))))
    return null;
  return typeof claims.sub === "string" && claims.sub.length > 0 ? claims.sub : null;
}

/** Tests only. */
export function resetJwksCache(): void {
  cache = null;
}
