/**
 * MONOLITH API (Cloudflare Worker, D-12). Routes per docs/03_ARCHITECTURE.md §2.
 * All Gemini calls go through AI Gateway from here, never from the client.
 */
import { Hono } from "hono";

export type Env = {
  ENVIRONMENT: string;
  SUPABASE_URL?: string;
  GEMINI_API_KEY?: string;
  AI_GATEWAY_ID?: string;
};

const app = new Hono<{ Bindings: Env }>();

app.get("/healthz", (c) =>
  c.json({ ok: true, service: "monolith-api", env: c.env?.ENVIRONMENT ?? "local" }),
);

app.notFound((c) => c.json({ error: "not_found" }, 404));

export default app;
