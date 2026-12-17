#!/usr/bin/env node
/**
 * D-58: give someone free Premium or tester access, or take it away.
 *
 *   node scripts/grant.mjs tester athlete@example.com "Beta tester" [days]
 *   node scripts/grant.mjs premium athlete@example.com "Gift" 30
 *   node scripts/grant.mjs revoke athlete@example.com
 *
 * Reads SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY from the environment (e.g. a git-ignored .env).
 * Never paste the service key into chat, a file in the repo, or a command that is logged.
 */
const [action, email, reason = "", days] = process.argv.slice(2);
const url = process.env.SUPABASE_URL?.replace(/\/+$/, "");
const key = process.env.SUPABASE_SERVICE_ROLE_KEY;

if (!["tester", "premium", "revoke"].includes(action) || !email) {
  console.error("Usage: grant.mjs <tester|premium|revoke> <email> [reason] [days]");
  process.exit(2);
}
if (!url || !key) {
  console.error("Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY first.");
  process.exit(2);
}
const headers = { apikey: key, Authorization: `Bearer ${key}`, "content-type": "application/json" };

async function findUserId(target) {
  for (let page = 1; page <= 50; page++) {
    const res = await fetch(`${url}/auth/v1/admin/users?page=${page}&per_page=1000`, { headers });
    if (!res.ok) throw new Error(`Listing users failed (${res.status}).`);
    const { users = [] } = await res.json();
    const hit = users.find((u) => (u.email ?? "").toLowerCase() === target.toLowerCase());
    if (hit) return hit.id;
    if (users.length < 1000) return null;
  }
  return null;
}

const userId = await findUserId(email);
if (!userId) {
  console.error("No account with that email. They need to sign in to the app once first.");
  process.exit(1);
}

if (action === "revoke") {
  const res = await fetch(`${url}/rest/v1/entitlement_grants?user_id=eq.${userId}`, {
    method: "DELETE",
    headers,
  });
  console.log(res.ok ? "Access removed." : `Failed (${res.status}).`);
  process.exit(res.ok ? 0 : 1);
}

const expires = days ? new Date(Date.now() + Number(days) * 86_400_000).toISOString() : null;
const res = await fetch(`${url}/rest/v1/entitlement_grants`, {
  method: "POST",
  headers: { ...headers, Prefer: "return=minimal" },
  body: JSON.stringify({
    user_id: userId,
    tier: action,
    reason: reason.slice(0, 200),
    expires_at: expires,
  }),
});
console.log(
  res.ok
    ? `Granted ${action}${expires ? ` until ${expires.slice(0, 10)}` : ""}.`
    : `Failed (${res.status}).`,
);
process.exit(res.ok ? 0 : 1);
