/**
 * Account deletion handler (C4, App Store requirement).
 * Verifies the caller's Supabase JWT, removes private user_media objects,
 * and deletes the auth user via the service role (cascading all user rows).
 */
import type { Context } from "hono";
import type { Env } from "./index";

interface AuthUser {
  id: string;
}

interface StorageObject {
  name: string;
}

async function verifyCaller(
  supabaseUrl: string,
  serviceKey: string,
  bearerToken: string,
): Promise<string | null> {
  const res = await fetch(`${supabaseUrl}/auth/v1/user`, {
    method: "GET",
    headers: {
      Authorization: `Bearer ${bearerToken}`,
      apikey: serviceKey,
    },
  });
  if (!res.ok) return null;
  const user = (await res.json().catch(() => null)) as AuthUser | null;
  return typeof user?.id === "string" && user.id.length > 0 ? user.id : null;
}

async function deleteUserStorage(
  supabaseUrl: string,
  serviceKey: string,
  userId: string,
): Promise<void> {
  const listRes = await fetch(`${supabaseUrl}/storage/v1/object/list/user_media`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${serviceKey}`,
      apikey: serviceKey,
      "content-type": "application/json",
    },
    body: JSON.stringify({ prefix: `${userId}/`, limit: 1000 }),
  });
  if (!listRes.ok) return;
  const objects = (await listRes.json().catch(() => [])) as StorageObject[];
  const prefixes = objects.map((o) => `${userId}/${o.name}`).filter((p) => p.length > 0);
  if (prefixes.length === 0) return;

  await fetch(`${supabaseUrl}/storage/v1/object/user_media`, {
    method: "DELETE",
    headers: {
      Authorization: `Bearer ${serviceKey}`,
      apikey: serviceKey,
      "content-type": "application/json",
    },
    body: JSON.stringify({ prefixes }),
  });
}

export async function handleDeleteAccount(c: Context<{ Bindings: Env }>) {
  const requestId = crypto.randomUUID();
  const startedAt = Date.now();
  const supabaseUrl = c.env?.SUPABASE_URL?.replace(/\/+$/, "");
  const serviceKey = c.env?.SUPABASE_SERVICE_ROLE_KEY;

  if (!supabaseUrl || !serviceKey) {
    return c.json({ error: "account_service_unconfigured", requestId }, 503);
  }

  const authHeader = c.req.header("authorization") ?? "";
  const token = authHeader.startsWith("Bearer ") ? authHeader.slice(7).trim() : "";
  if (!token) {
    return c.json({ error: "unauthorized", requestId }, 401);
  }

  const userId = await verifyCaller(supabaseUrl, serviceKey, token);
  if (!userId) {
    return c.json({ error: "unauthorized", requestId }, 401);
  }

  await deleteUserStorage(supabaseUrl, serviceKey, userId);

  const delRes = await fetch(`${supabaseUrl}/auth/v1/admin/users/${encodeURIComponent(userId)}`, {
    method: "DELETE",
    headers: {
      Authorization: `Bearer ${serviceKey}`,
      apikey: serviceKey,
    },
  });

  const latencyMs = Date.now() - startedAt;
  console.log(
    JSON.stringify({ requestId, route: "DELETE /v1/account", status: delRes.status, latencyMs }),
  );

  if (!delRes.ok) {
    return c.json({ error: "delete_failed", requestId }, 502);
  }

  return c.json({ deleted: true, requestId }, 200);
}
