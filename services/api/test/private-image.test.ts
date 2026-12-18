import { afterEach, describe, expect, it, vi } from "vitest";
import { fetchPrivateImage, isOwnSignedUrl, MAX_IMAGE_BYTES } from "../src/private-image";

const SUPA = "https://staging.supabase.co";
const own = `${SUPA}/storage/v1/object/sign/user_media/test-user-1/meal.jpg?token=x`;

afterEach(() => vi.unstubAllGlobals());

describe("private image fetch (audit 18 Dec)", () => {
  it("only allows the caller's own folder on our host", () => {
    expect(isOwnSignedUrl(own, SUPA, "test-user-1")).toBe(true);
    expect(isOwnSignedUrl(own, SUPA, "test-user-2")).toBe(false);
    expect(
      isOwnSignedUrl(
        `${SUPA}/storage/v1/object/sign/user_media/test-user-1/../test-user-2/a.jpg`,
        SUPA,
        "test-user-1",
      ),
    ).toBe(false);
    expect(
      isOwnSignedUrl(
        "https://evil.example.com/storage/v1/object/sign/user_media/test-user-1/a.jpg",
        SUPA,
        "test-user-1",
      ),
    ).toBe(false);
    expect(
      isOwnSignedUrl(
        `${SUPA}/storage/v1/object/public/other/test-user-1/a.jpg`,
        SUPA,
        "test-user-1",
      ),
    ).toBe(false);
    expect(isOwnSignedUrl(own, undefined, "test-user-1")).toBe(false);
  });

  it("refuses files that are not images or are too large", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(async () => new Response("<html>", { headers: { "content-type": "text/html" } })),
    );
    expect(await fetchPrivateImage(own, SUPA, "test-user-1")).toEqual({
      ok: false,
      error: "not_an_image",
    });
    vi.stubGlobal(
      "fetch",
      vi.fn(
        async () =>
          new Response("x", {
            headers: {
              "content-type": "image/jpeg",
              "content-length": String(MAX_IMAGE_BYTES + 1),
            },
          }),
      ),
    );
    expect(await fetchPrivateImage(own, SUPA, "test-user-1")).toEqual({
      ok: false,
      error: "image_too_large",
    });
  });

  it("passes a real image through as base64", async () => {
    vi.stubGlobal(
      "fetch",
      vi.fn(
        async () =>
          new Response(new Uint8Array([255, 216, 255]), {
            headers: { "content-type": "image/jpeg" },
          }),
      ),
    );
    const r = await fetchPrivateImage(own, SUPA, "test-user-1");
    expect(r).toEqual({ ok: true, part: { inlineData: { mimeType: "image/jpeg", data: "/9j/" } } });
  });
});
