import { describe, expect, it } from "vitest";
import { ALL_PROMPTS, PROMPTS, renderPrompt } from "../src/prompts";

/**
 * D-59: each prompt's text is pinned to its version. If you change a prompt, bump its version,
 * update the fingerprint here and the row in docs/22_AI_PROMPTS.md, and say why in the PR.
 */
const PINNED: Record<string, [version: string, fingerprint: string]> = {
  "food.estimate": ["2.0.0", "e34f6b7c5e09"],
  "bodycomp.photo": ["2.0.0", "31e4f82b1d76"],
  "bodycomp.scan": ["2.0.0", "90bc7febd356"],
  "program.import": ["2.0.0", "23d80f080c10"],
  "program.design": ["3.0.0", "17537ef879a6"],
  "insights.weekly": ["2.1.0", "c42e7db4cb1b"],
  "refine.classify": ["2.0.0", "785d116afd84"],
};

async function fingerprint(text: string): Promise<string> {
  const d = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return [...new Uint8Array(d)]
    .slice(0, 6)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

describe("D-59 prompt registry", () => {
  it("every prompt is pinned, and its text matches the pinned version", async () => {
    expect(Object.keys(PINNED).sort()).toEqual(ALL_PROMPTS.map((p) => p.id).sort());
    for (const p of ALL_PROMPTS) {
      const [version, fp] = PINNED[p.id] ?? ["", ""];
      expect(p.version, `${p.id}: bump the version when the text changes`).toBe(version);
      expect(
        await fingerprint(p.system),
        `${p.id}@${p.version}: text changed without a version bump`,
      ).toBe(fp);
    }
  });

  it("ids are unique and prompts never describe JSON shapes in prose (the schema does)", () => {
    expect(new Set(ALL_PROMPTS.map((p) => p.id)).size).toBe(ALL_PROMPTS.length);
    for (const p of ALL_PROMPTS) {
      expect(p.system, p.id).not.toMatch(/\{\s*\w+\s*:/);
      expect(p.system, p.id).toContain("response schema");
    }
  });

  it("the docs table lists every prompt at its current version", async () => {
    const fsModule = "node:fs";
    const { readFileSync } = (await import(fsModule)) as {
      readFileSync: (u: URL, e: string) => string;
    };
    const doc = readFileSync(new URL("../../../docs/22_AI_PROMPTS.md", import.meta.url), "utf8");
    for (const p of ALL_PROMPTS)
      expect(doc, p.id).toMatch(
        new RegExp(
          `\`${p.id.replace(".", "\\.")}\`\\s*\\|\\s*${p.version.replaceAll(".", "\\.")}\\s*\\|`,
        ),
      );
  });

  it("fills only declared placeholders", () => {
    const text = renderPrompt(PROMPTS.bodyCompPhoto, { baseline: "18%", weightChange: -0.4 });
    expect(text).toContain("was 18% and weight changed -0.4 kg");
    expect(text).not.toMatch(/\{\w+\}/);
  });
});
