/**
 * D-59: one way to hold Gemini to a schema and read its reply, for every AI route.
 * - responseSchemaFor(): the Zod output schema as the JSON Schema Gemini enforces (responseJsonSchema).
 * - parseAiOutput(): JSON → Zod, with a single pass of safe repairs for drift that keeps meaning
 *   (rounding a kcal, a question sent as an object, a number sent as a string).
 * - issueSummary(): field paths and codes for logs. Never values: replies can contain user data.
 */
import { z } from "zod";

/** JSON Schema keywords Gemini's responseJsonSchema honours; everything else is dropped. */
const KEEP = new Set([
  "type",
  "properties",
  "required",
  "items",
  "enum",
  "minimum",
  "maximum",
  "minItems",
  "maxItems",
  "anyOf",
  "additionalProperties",
  "description",
]);

function prune(node: unknown): unknown {
  if (Array.isArray(node)) return node.map(prune);
  if (!node || typeof node !== "object") return node;
  const out: Record<string, unknown> = {};
  for (const [k, v] of Object.entries(node as Record<string, unknown>)) {
    if (k === "const") out.enum = [v];
    else if (k === "properties" && v && typeof v === "object") {
      out.properties = Object.fromEntries(Object.entries(v).map(([p, s]) => [p, prune(s)]));
    } else if (KEEP.has(k)) out[k] = prune(v);
  }
  // Safe-integer bounds from z.int() add nothing and some validators reject them.
  if (typeof out.minimum === "number" && out.minimum <= Number.MIN_SAFE_INTEGER) delete out.minimum;
  if (typeof out.maximum === "number" && out.maximum >= Number.MAX_SAFE_INTEGER) delete out.maximum;
  return out;
}

const cache = new WeakMap<z.ZodType, unknown>();

export function responseSchemaFor(schema: z.ZodType): unknown {
  const hit = cache.get(schema);
  if (hit) return hit;
  const json = prune(z.toJSONSchema(schema, { io: "output", unrepresentable: "any" }));
  cache.set(schema, json);
  return json;
}

/** generationConfig every AI route sends. */
export function structuredConfig(schema: z.ZodType, seed?: number): Record<string, unknown> {
  return {
    responseMimeType: "application/json",
    responseJsonSchema: responseSchemaFor(schema),
    ...(seed !== undefined ? { seed } : {}),
  };
}

type Issue = {
  path: PropertyKey[];
  code: string;
  expected?: string;
  origin?: string;
  maximum?: number | bigint;
};

function getAt(root: unknown, path: PropertyKey[]): unknown {
  let cur = root;
  for (const k of path) cur = (cur as Record<PropertyKey, unknown> | null)?.[k];
  return cur;
}

function setAt(root: unknown, path: PropertyKey[], value: unknown): void {
  const parent = getAt(root, path.slice(0, -1)) as Record<PropertyKey, unknown> | null;
  const key = path[path.length - 1];
  if (parent && typeof parent === "object" && key !== undefined) parent[key] = value;
}

/** First string inside an object such as { question: "..." } or { text: "...", options: [...] }. */
function firstString(v: unknown): string | undefined {
  if (typeof v === "string") return v;
  if (!v || typeof v !== "object") return undefined;
  for (const x of Object.values(v)) if (typeof x === "string" && x.trim()) return x;
  return undefined;
}

function repair(json: unknown, issues: Issue[]): boolean {
  let changed = false;
  for (const issue of issues) {
    const v = getAt(json, issue.path);
    let next: unknown;
    if (issue.expected === "string") next = firstString(v);
    else if (issue.code === "too_big" && issue.origin === "string" && typeof v === "string")
      next = v.slice(0, Number(issue.maximum)).trim();
    else if (issue.code === "too_big" && issue.origin === "array" && Array.isArray(v))
      next = v.slice(0, Number(issue.maximum));
    else if (issue.expected === "number" || issue.expected === "int") {
      const n =
        typeof v === "string"
          ? Number(v.replace(/[^\d.-]/g, ""))
          : typeof v === "number"
            ? v
            : Number.NaN;
      if (Number.isFinite(n)) next = issue.expected === "int" ? Math.round(n) : n;
    }
    if (next !== undefined && next !== v) {
      setAt(json, issue.path, next);
      changed = true;
    }
  }
  return changed;
}

export type AiParse<T> = { ok: true; data: T; repaired: boolean } | { ok: false; issues: string[] };

export function parseAiOutput<T>(schema: z.ZodType<T>, text: string): AiParse<T> {
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch {
    return { ok: false, issues: [text.length === 0 ? "empty_reply" : "not_json"] };
  }
  const first = schema.safeParse(json);
  if (first.success) return { ok: true, data: first.data, repaired: false };
  const issues = first.error.issues as Issue[];
  if (repair(json, issues)) {
    const second = schema.safeParse(json);
    if (second.success) return { ok: true, data: second.data, repaired: true };
    return { ok: false, issues: issueSummary(second.error.issues as Issue[]) };
  }
  return { ok: false, issues: issueSummary(issues) };
}

/** "items.0.kcal:invalid_type(int)" — paths with array indexes collapsed, at most 5. */
export function issueSummary(issues: Issue[]): string[] {
  const seen = new Set<string>();
  for (const i of issues) {
    const path = i.path.map((p) => (typeof p === "number" ? "#" : String(p))).join(".") || "(root)";
    seen.add(`${path}:${i.code}${i.expected ? `(${i.expected})` : ""}`);
  }
  return [...seen].slice(0, 5);
}

/**
 * Joins every non-thought text part of the first candidate and strips ```json fences.
 * Gemini 4 can split output across parts and attach thought signatures, so parts[0] alone is unreliable.
 */
export function geminiText(payload: unknown): string {
  const parts =
    (
      payload as {
        candidates?: Array<{ content?: { parts?: Array<{ text?: string; thought?: boolean }> } }>;
      } | null
    )?.candidates?.[0]?.content?.parts ?? [];
  const joined = parts
    .filter((p) => !p.thought && typeof p.text === "string")
    .map((p) => p.text)
    .join("")
    .trim();
  return joined
    .replace(/^```(?:json)?\s*/i, "")
    .replace(/\s*```$/, "")
    .trim();
}
