/**
 * Account deletion handler (C4, App Store requirement).
 * Verifies the caller's Supabase JWT, removes private user_media objects,
 * and deletes the auth user via the service role (cascading all user rows).
 */
import type { Context } from "hono";
import type { AppEnv, Env } from "./index";

interface AuthUser {
  id: string;
}

interface StorageObject {
  name: string;
  id?: string | null;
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

/**
 * W3.3: removes every object under `<userId>/`, folders included, and reports failure so the
 * account is only deleted once its media is gone (the app can retry).
 */
export async function deleteUserStorage(
  supabaseUrl: string,
  serviceKey: string,
  userId: string,
): Promise<boolean> {
  const headers = {
    Authorization: `Bearer ${serviceKey}`,
    apikey: serviceKey,
    "content-type": "application/json",
  };
  const files: string[] = [];
  const queue = [`${userId}/`];
  for (let guard = 0; queue.length > 0 && guard < 200; guard++) {
    const prefix = queue.shift() as string;
    for (let offset = 0; ; offset += 1000) {
      const listRes = await fetch(`${supabaseUrl}/storage/v1/object/list/user_media`, {
        method: "POST",
        headers,
        body: JSON.stringify({ prefix, limit: 1000, offset }),
      }).catch(() => null);
      if (!listRes?.ok) return false;
      const objects = (await listRes.json().catch(() => null)) as StorageObject[] | null;
      if (!objects) return false;
      for (const o of objects) {
        // Folders come back without an id; list inside them too.
        if (o.id === null || o.id === undefined) queue.push(`${prefix}${o.name}/`);
        else files.push(`${prefix}${o.name}`);
      }
      if (objects.length < 1000) break;
    }
  }
  for (let i = 0; i < files.length; i += 500) {
    const res = await fetch(`${supabaseUrl}/storage/v1/object/user_media`, {
      method: "DELETE",
      headers,
      body: JSON.stringify({ prefixes: files.slice(i, i + 500) }),
    }).catch(() => null);
    if (!res?.ok) return false;
  }
  return true;
}

export async function handleDeleteAccount(c: Context<AppEnv>) {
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

  if (!(await deleteUserStorage(supabaseUrl, serviceKey, userId))) {
    console.log(
      JSON.stringify({ requestId, route: "DELETE /v1/account", status: 502, step: "storage" }),
    );
    return c.json({ error: "storage_cleanup_failed", requestId }, 502);
  }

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
