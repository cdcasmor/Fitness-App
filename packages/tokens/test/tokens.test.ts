import { describe, expect, it } from "vitest";
import tokens from "../src/tokens.json";

describe("design tokens match locked decisions (D-11)", () => {
  it("primary is #CCFF00", () => expect(tokens.color.primary).toBe("#CCFF00"));
  it("D-39: cards and controls are rounded", () => {
    expect(tokens.radius.card).toBeGreaterThanOrEqual(12);
    expect(tokens.radius.control).toBeGreaterThanOrEqual(12);
  });
  it("every colour is a 6-digit hex", () => {
    for (const v of Object.values(tokens.color)) expect(v).toMatch(/^#[0-9A-F]{6}$/);
  });
});
