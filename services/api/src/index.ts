/**
 * MONOLITH API (Cloudflare Worker, D-12). Routes per docs/03_ARCHITECTURE.md §2.
 * All Gemini calls go through AI Gateway from here, never from the client.
 */
import { nextTarget } from "@monolith/nsod";
import { LastExercisePerformance, NsodContext } from "@monolith/schemas";
import { Hono } from "hono";
import { z } from "zod";
import { handleDeleteAccount } from "./account";
import { handleAiBodyComp, handleAiScanExtract } from "./ai-bodycomp";
import { handleAiFood } from "./ai-food";
import { handleAiProgramImport } from "./ai-import";
import { handleAiInsights } from "./ai-insights";
import { handleAiProgram } from "./ai-program";
import { handleAiRefine } from "./ai-refine";
import { requireUser } from "./auth";
import { handleFoodBarcode, handleFoodSearch } from "./food-db";

export type Env = {
  ENVIRONMENT: string;
  SUPABASE_URL?: string;
  SUPABASE_ANON_KEY?: string;
  SUPABASE_SERVICE_ROLE_KEY?: string;
  GEMINI_API_KEY?: string;
  FDC_API_KEY?: string;
  AI_GATEWAY_ID?: string;
  CF_ACCOUNT_ID?: string;
  AI_MODEL_REASONING?: string;
  AI_MODEL_FAST?: string;
  AI_MODEL_VISION?: string;
};

const app = new Hono<{ Bindings: Env }>();

app.get("/healthz", (c) =>
  c.json({ ok: true, service: "monolith-api", env: c.env?.ENVIRONMENT ?? "local" }),
);

/**
 * POST /v1/nsod/next: next-session targets for up to 30 exercises.
 * Stateless pure compute (stores nothing, no user data). Auth/App Attest arrive with M7.
 */
const NsodBatch = z.object({
  context: NsodContext,
  items: z.array(LastExercisePerformance).min(1).max(30),
});

app.post("/v1/nsod/next", async (c) => {
  const body = await c.req.json().catch(() => null);
  const parsed = NsodBatch.safeParse(body);
  if (!parsed.success) return c.json({ error: "invalid_request" }, 400);
  const { context, items } = parsed.data;
  return c.json({
    targets: items.map((last) => ({ exerciseId: last.exerciseId, ...nextTarget(last, context) })),
  });
});

app.delete("/v1/account", (c) => handleDeleteAccount(c));

app.use("/v1/ai/*", requireUser);
app.post("/v1/ai/program", (c) => handleAiProgram(c));
app.post("/v1/ai/program-import", (c) => handleAiProgramImport(c));
app.post("/v1/ai/refine", (c) => handleAiRefine(c));
app.post("/v1/ai/food", (c) => handleAiFood(c));
app.post("/v1/ai/bodycomp", (c) => handleAiBodyComp(c));
app.post("/v1/ai/scan-extract", (c) => handleAiScanExtract(c));
app.post("/v1/ai/insights", (c) => handleAiInsights(c));

app.use("/v1/food/*", requireUser);
app.get("/v1/food/search", (c) => handleFoodSearch(c));
app.get("/v1/food/barcode/:code", (c) => handleFoodBarcode(c));

app.notFound((c) => c.json({ error: "not_found" }, 404));

export default app;
