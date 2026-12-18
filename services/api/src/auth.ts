/**
 * SEC1: every /v1/ai/* route requires a Supabase access token (Bearer).
 * The token's signature is checked locally against the project's signing keys (jwt.ts); tokens that
 * can't be decided locally are checked with Supabase (GET /auth/v1/user). The verified user id is
 * the only rate-limit key. Fails closed (503) when the Worker is not configured.
 */
import type { MiddlewareHandler } from "hono";
import { verifyLocally } from "./jwt";

export type AuthEnv = {
  SUPABASE_URL?: string;
  SUPABASE_ANON_KEY?: string;
  AI_LIMITER?: { limit(options: { key: string }): Promise<{ success: boolean }> };
};

const PER_MINUTE = 10;
const PER_DAY = 200;
const hits = new Map<string, number[]>();

/** Pure sliding-window limiter; exported for tests. */
export function allowUser(userId: string, now = Date.now(), store = hits): boolean {
  const day = (store.get(userId) ?? []).filter((t) => now - t < 86_400_000);
  const minute = day.filter((t) => now - t < 60_000);
  if (minute.length >= PER_MINUTE || day.length >= PER_DAY) {
    store.set(userId, day);
    return false;
  }
  day.push(now);
  store.set(userId, day);
  return true;
}

export async function verifyUser(
  env: AuthEnv,
  authHeader: string | undefined,
): Promise<string | null> {
  const token = authHeader?.match(/^Bearer\s+(.+)$/i)?.[1];
  if (!token || !env.SUPABASE_URL || !env.SUPABASE_ANON_KEY) return null;
  const local = await verifyLocally(env.SUPABASE_URL, token);
  if (local !== undefined) return local;
  const res = await fetch(`${env.SUPABASE_URL}/auth/v1/user`, {
    headers: { Authorization: `Bearer ${token}`, apikey: env.SUPABASE_ANON_KEY },
  }).catch(() => null);
  if (!res?.ok) return null;
  const user = (await res.json().catch(() => null)) as { id?: unknown } | null;
  return typeof user?.id === "string" && user.id.length > 0 ? user.id : null;
}

export const requireUser: MiddlewareHandler<{
  Bindings: AuthEnv;
  Variables: { userId: string };
}> = async (c, next) => {
  if (!c.env?.SUPABASE_URL || !c.env?.SUPABASE_ANON_KEY) {
    return c.json({ error: "auth_not_configured" }, 503);
  }
  const userId = await verifyUser(c.env, c.req.header("Authorization"));
  if (!userId) return c.json({ error: "unauthorized" }, 401);
  // D-58: one shared per-minute counter across Worker copies when the binding exists; if the binding
  // errors, this copy's own counter decides instead of letting the request through.
  const shared = c.env.AI_LIMITER
    ? await c.env.AI_LIMITER.limit({ key: userId }).catch(() => null)
    : null;
  const allowed = shared ? shared.success : allowUser(userId);
  if (!allowed) return c.json({ error: "rate_limited" }, 429);
  c.set("userId", userId);
  await next();
};
