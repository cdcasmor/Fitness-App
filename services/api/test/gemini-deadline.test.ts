import { afterEach, describe, expect, it, vi } from "vitest";
import { z } from "zod";
import {
  CLIENT_SAFETY_MARGIN_MS,
  callGeminiStructured,
  computeDeadlineMs,
  effectiveTimeoutMs,
  geminiFetch,
} from "../src/gemini";
import type { PromptSpec } from "../src/prompts";

const dummyPrompt: PromptSpec<{ ok: boolean }> = {
  id: "test.deadline",
  version: "1.0.0",
  route: "POST /v1/ai/test",
  purpose: "Deadline unit test",
  system: "Return JSON.",
  output: z.object({ ok: z.boolean() }),
};

describe("M2 Gemini deadline and error contract", () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it("computes deadline with 5s safety margin and clamps client timeout header", () => {
    const start = 1_000_000;
    expect(computeDeadlineMs("60", 100_000, start)).toBe(start + 60_000 - CLIENT_SAFETY_MARGIN_MS);
    expect(computeDeadlineMs("5", 60_000, start)).toBe(start + 10_000 - CLIENT_SAFETY_MARGIN_MS);
    expect(computeDeadlineMs("500", 60_000, start)).toBe(start + 120_000 - CLIENT_SAFETY_MARGIN_MS);
    expect(computeDeadlineMs(undefined, 60_000, start)).toBe(
      start + 60_000 - CLIENT_SAFETY_MARGIN_MS,
    );
  });

  it("caps attempt timeout to remaining deadline budget", () => {
    const now = 1_000_000;
    expect(effectiveTimeoutMs(35_000, now + 8_000, now)).toBe(8_000);
    expect(effectiveTimeoutMs(25_000, now + 50_000, now)).toBe(25_000);
  });

  it("skips fallback call when remaining deadline is below MIN_FALLBACK_MS", async () => {
    const fetchMock = vi
      .spyOn(globalThis, "fetch")
      .mockResolvedValueOnce(new Response(null, { status: 500 }));
    const tightDeadline = Date.now() + 2_500;
    const res = await geminiFetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-4-hydrogen:generateContent",
      { method: "POST" },
      25_000,
      undefined,
      tightDeadline,
    );
    expect(fetchMock).toHaveBeenCalledTimes(1);
    expect(res.status).toBe(504);
  });

  it("returns 503 ai_overloaded with retryAfterS on upstream 429", async () => {
    vi.spyOn(globalThis, "fetch").mockResolvedValue(new Response(null, { status: 429 }));
    const res = await callGeminiStructured({
      env: { ENVIRONMENT: "test", GEMINI_API_KEY: "test-key" },
      route: "POST /v1/ai/test",
      tier: "fast",
      prompt: dummyPrompt,
      parts: [{ text: "hello" }],
      clientTimeoutHeader: "60",
    });
    expect(res.ok).toBe(false);
    if (!res.ok) {
      expect(res.status).toBe(503);
      expect(res.error).toBe("ai_overloaded");
      expect(res.retryAfterS).toBe(15);
    }
  });

  it("returns 504 ai_timeout with retryAfterS when upstream times out", async () => {
    vi.spyOn(globalThis, "fetch").mockRejectedValue(new DOMException("Timed out", "TimeoutError"));
    const res = await callGeminiStructured({
      env: { ENVIRONMENT: "test", GEMINI_API_KEY: "test-key" },
      route: "POST /v1/ai/test",
      tier: "fast",
      prompt: dummyPrompt,
      parts: [{ text: "hello" }],
      clientTimeoutHeader: "60",
    });
    expect(res.ok).toBe(false);
    if (!res.ok) {
      expect(res.status).toBe(504);
      expect(res.error).toBe("ai_timeout");
      expect(res.retryAfterS).toBe(5);
    }
  });
});
