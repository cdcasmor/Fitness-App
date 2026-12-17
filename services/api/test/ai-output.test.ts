import { FoodAnalyzeResponseSchema } from "@monolith/schemas";
import { describe, expect, it } from "vitest";
import { parseAiOutput, responseSchemaFor } from "../src/ai-output";
import { ALL_PROMPTS } from "../src/prompts";

const meal = {
  items: [{ name: "Roast chicken", grams: 150, kcal: 247.5, protein: 46, carbs: 0, fat: 5.4 }],
  kcal: "248",
  protein: 46,
  carbs: 0,
  fat: 5.4,
  confidence: 0.7,
  questions: [{ question: "Was the skin eaten?", options: ["yes", "no"] }],
};

describe("D-59 AI output handling", () => {
  it("repairs drift that keeps meaning: decimal kcal, numeric strings, question objects", () => {
    const r = parseAiOutput(FoodAnalyzeResponseSchema, JSON.stringify(meal));
    expect(r.ok).toBe(true);
    if (!r.ok) return;
    expect(r.repaired).toBe(true);
    expect(r.data.items[0]?.kcal).toBe(248);
    expect(r.data.kcal).toBe(248);
    expect(r.data.questions).toEqual(["Was the skin eaten?"]);
  });

  it("shortens an over-long text field instead of failing the whole reply", () => {
    const long = {
      ...meal,
      items: [{ ...meal.items[0], name: "Roast chicken thigh ".repeat(10) }],
    };
    const r = parseAiOutput(FoodAnalyzeResponseSchema, JSON.stringify(long));
    expect(r.ok && r.data.items[0]?.name.length).toBeLessThanOrEqual(120);
  });

  it("still rejects replies that are missing data, and names only the fields", () => {
    const r = parseAiOutput(FoodAnalyzeResponseSchema, JSON.stringify({ items: [], kcal: 0 }));
    expect(r.ok).toBe(false);
    if (r.ok) return;
    expect(r.issues.join(" ")).toContain("items");
    expect(r.issues.join(" ")).not.toContain("Roast");
  });

  it("reports non-JSON and empty replies", () => {
    expect(parseAiOutput(FoodAnalyzeResponseSchema, "Sorry, I can't")).toEqual({
      ok: false,
      issues: ["not_json"],
    });
    expect(parseAiOutput(FoodAnalyzeResponseSchema, "")).toEqual({
      ok: false,
      issues: ["empty_reply"],
    });
  });

  it("gives Gemini a schema for every prompt, using only keywords it supports", () => {
    const allowed = new Set([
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
    for (const p of ALL_PROMPTS) {
      const schema = responseSchemaFor(p.output) as Record<string, unknown>;
      expect(schema.type, p.id).toBe("object");
      const walk = (node: unknown, inProps = false): void => {
        if (Array.isArray(node)) {
          for (const n of node) walk(n);
          return;
        }
        if (!node || typeof node !== "object") return;
        for (const [k, v] of Object.entries(node)) {
          if (!inProps) expect(allowed.has(k), `${p.id}: ${k}`).toBe(true);
          walk(v, k === "properties" && !inProps);
        }
      };
      walk(schema);
    }
  });
});
