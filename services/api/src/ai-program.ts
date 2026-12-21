/**
 * POST /v1/ai/program (A1/F-04): Gemini proposes exercise selection/order from catalogue IDs only;
 * the Worker fills EVERY set/rep/RPE/load number deterministically with NSOD starting rules.
 */
import {
  type Periodization,
  type ProgramProposal,
  type ProgramRequest,
  ProgramRequestSchema,
  type ProgramResponse,
  ProgramSchema,
} from "@monolith/schemas";
import type { Context } from "hono";
import { meterOf } from "./ai-gate";
import { catalogFor } from "./catalog";
import { callGeminiStructured } from "./gemini";
import type { AppEnv } from "./index";
import { guardSession } from "./program-guards";
import { PROMPTS } from "./prompts";

/** Deterministic 32-bit FNV-1a seed so identical inputs yield identical structure. */
export function computeProgramSeed(req: ProgramRequest): number {
  const canonical = JSON.stringify({
    goal: req.goal,
    experience: req.experience,
    daysPerWeek: req.daysPerWeek,
    equipment: [...new Set(req.equipment)].sort(),
    sessionLengthMin: req.sessionLengthMin,
  });
  let hash = 0x811c9dc5;
  for (let i = 0; i < canonical.length; i++) {
    hash ^= canonical.charCodeAt(i);
    hash = Math.imul(hash, 0x01000193);
  }
  return (hash >>> 0) & 0x7fffffff;
}

/** NSOD starting prescription rules (D-04, D-31): Gemini never sets numbers. */
export function applyNsodStartingRules(
  req: ProgramRequest,
  proposal: ProgramProposal,
  seed: number,
): ProgramResponse {
  const periodization: Periodization =
    req.experience === "beginner"
      ? proposal.periodization === "double_progression"
        ? "double_progression"
        : "linear"
      : (proposal.periodization ?? "double_progression");

  const shortSession = req.sessionLengthMin <= 40;
  const sessions = proposal.sessions.slice(0, req.daysPerWeek).map((session, sessionIndex) => {
    let order = 0;
    const exercises = guardSession(session.blocks, req.sessionLengthMin).flatMap((blk) =>
      blk.exerciseIds.map((exerciseId) => {
        const repRange =
          blk.block === 1
            ? req.goal === "strength"
              ? { min: 3, max: 5 }
              : req.goal === "hypertrophy"
                ? { min: 6, max: 10 }
                : { min: 3, max: 6 }
            : blk.block === 2
              ? { min: 8, max: 12 }
              : { min: 12, max: 15 };
        const sets = blk.block === 3 ? 2 : shortSession && blk.block === 2 ? 2 : 3;
        return {
          order: order++,
          block: blk.block,
          exerciseId,
          sets,
          repMin: repRange.min,
          repMax: repRange.max,
          // Baseline/uncalibrated sets start at rep-range midpoint (6–10 → 8, 3–5 → 4, 3–6 → 5; Feedback #15).
          repsTarget: Math.ceil((repRange.min + repRange.max) / 2),
          loadKg: 0,
          rpeTarget: 8.5,
          reason: "Enter your working weight on the first session.",
        };
      }),
    );
    return { sessionIndex, label: session.label, exercises };
  });

  return ProgramSchema.parse({
    seed,
    split: proposal.split,
    periodization,
    weeks: 6,
    rationale: proposal.whyItFits.join(" "),
    splitType: proposal.splitType,
    whyItFits: proposal.whyItFits,
    sessions,
  });
}

function findUnknownExerciseIds(proposal: ProgramProposal, knownIds: Set<string>): string[] {
  const unknown: string[] = [];
  for (const session of proposal.sessions) {
    for (const blk of session.blocks) {
      for (const id of blk.exerciseIds) {
        if (!knownIds.has(id)) unknown.push(id);
      }
    }
  }
  return unknown;
}

export async function handleAiProgram(c: Context<AppEnv>) {
  // Auth + per-user rate limit are enforced by requireUser middleware (SEC1).

  const body = await c.req.json().catch(() => null);
  const parsedReq = ProgramRequestSchema.safeParse(body);
  if (!parsedReq.success) {
    return c.json({ error: "invalid_request" }, 400);
  }

  const req = parsedReq.data;
  const seed = computeProgramSeed(req);
  const known = catalogFor(req.catalogVersion);
  const knownIds = new Set(known.map((e) => e.id));
  const toPrompt = (e: (typeof known)[number]) => ({
    id: e.id,
    pattern: e.pattern,
    equipment: e.equipment,
    level: e.level,
    mechanics: e.mechanics,
  });
  const allowedCatalogue = known.filter((e) => req.equipment.includes(e.equipment)).map(toPrompt);
  const catalogueForPrompt = allowedCatalogue.length > 0 ? allowedCatalogue : known.map(toPrompt);

  const userPayload = JSON.stringify({
    goal: req.goal,
    experience: req.experience,
    daysPerWeek: req.daysPerWeek,
    sessionLengthMin: req.sessionLengthMin,
    limitations: req.limitations ?? "",
    customGoal: req.customGoal ?? "",
    bodyGoal: req.bodyGoal,
    weeklyRatePctBw: req.weeklyRatePctBw,
    activityJob: req.activityJob,
    dailySteps: req.dailySteps,
    ageYears: req.ageYears,
    sex: req.sex,
    catalogue: catalogueForPrompt,
  });

  const ai = await callGeminiStructured({
    env: c.env,
    meter: meterOf(c),
    route: "POST /v1/ai/program",
    tier: "reasoning",
    prompt: PROMPTS.programDesign,
    parts: [{ text: `INPUT_JSON:\n${userPayload}` }],
    seed,
    clientTimeoutHeader: c.req.header("X-Client-Timeout"),
    defaultBudgetMs: 100_000,
    extraValidate: (proposal) => {
      const unknown = findUnknownExerciseIds(proposal, knownIds);
      return unknown.length > 0 ? `unknown exerciseIds: ${unknown.join(", ")}` : null;
    },
  });

  if (!ai.ok) {
    return c.json(
      {
        error: ai.error,
        ...(ai.retryAfterS ? { retryAfterS: ai.retryAfterS } : {}),
        requestId: ai.requestId,
      },
      ai.status,
    );
  }

  const program = applyNsodStartingRules(req, ai.data, seed);
  return c.json(program, 200);
}
