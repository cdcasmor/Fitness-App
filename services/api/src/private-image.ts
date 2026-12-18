/**
 * Fetches a photo the app uploaded to the private `user_media` bucket, for an AI route (audit 18 Dec).
 * Only signed URLs on our Supabase host, inside the caller's own folder, are fetched (no SSRF, no reading
 * another user's photo with a leaked link); only images, at most 8 MB, are passed on to Gemini.
 */

export const MAX_IMAGE_BYTES = 8 * 1024 * 1024;
const IMAGE_TYPES = new Set(["image/jpeg", "image/png", "image/heic", "image/heif", "image/webp"]);

export type ImagePart = { inlineData: { mimeType: string; data: string } };
export type ImageResult =
  | { ok: true; part: ImagePart }
  | {
      ok: false;
      error: "invalid_image_url" | "image_fetch_failed" | "image_too_large" | "not_an_image";
    };

/** True for https://<our host>/storage/v1/object/sign/user_media/<userId>/… */
export function isOwnSignedUrl(
  raw: string,
  supabaseUrl: string | undefined,
  userId: string,
): boolean {
  if (!supabaseUrl || !userId) return false;
  try {
    const u = new URL(raw);
    if (u.protocol !== "https:" || u.host !== new URL(supabaseUrl).host) return false;
    const path = decodeURIComponent(u.pathname);
    if (path.includes("..")) return false;
    return path.startsWith(`/storage/v1/object/sign/user_media/${userId}/`);
  } catch {
    return false;
  }
}

export function bytesToBase64(bytes: Uint8Array): string {
  let binary = "";
  for (let i = 0; i < bytes.length; i += 0x8000) {
    binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  }
  return btoa(binary);
}

export async function fetchPrivateImage(
  raw: string,
  supabaseUrl: string | undefined,
  userId: string,
): Promise<ImageResult> {
  if (!isOwnSignedUrl(raw, supabaseUrl, userId)) return { ok: false, error: "invalid_image_url" };
  const res = await fetch(raw).catch(() => null);
  if (!res?.ok) return { ok: false, error: "image_fetch_failed" };
  const mimeType = (res.headers.get("content-type")?.split(";")[0] ?? "").trim().toLowerCase();
  if (!IMAGE_TYPES.has(mimeType)) return { ok: false, error: "not_an_image" };
  if (Number(res.headers.get("content-length") ?? 0) > MAX_IMAGE_BYTES) {
    return { ok: false, error: "image_too_large" };
  }
  const bytes = new Uint8Array(await res.arrayBuffer());
  if (bytes.byteLength > MAX_IMAGE_BYTES) return { ok: false, error: "image_too_large" };
  return { ok: true, part: { inlineData: { mimeType, data: bytesToBase64(bytes) } } };
}
