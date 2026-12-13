/**
 * Pure F-14 body-composition smoothing rules:
 * - ±1.5% cap relative to baseline for photo estimates (scans are never capped).
 * - Scan anchors carry 2× weight inside the rolling 14-day average window.
 */
import type { BodyCompHistoryPoint } from "@monolith/schemas";

export const MAX_PHOTO_DELTA_PCT = 1.5;
export const SMOOTHING_WINDOW_DAYS = 14;

export interface SmoothedResult {
  rawBfPct: number;
  cappedBfPct: number;
  smoothedBfPct: number;
  clampedToCap: boolean;
}

function roundTenth(v: number): number {
  return Math.round(v * 10) / 10;
}

export function smoothBodyCompEstimate(input: {
  rawBfPct: number;
  baselineBfPct?: number | null;
  history: BodyCompHistoryPoint[];
  now?: Date;
  isScanAnchor?: boolean;
}): SmoothedResult {
  const nowMs = (input.now ?? new Date()).getTime();
  const raw = roundTenth(input.rawBfPct);
  const isScan = input.isScanAnchor === true;

  let capped = raw;
  let clampedToCap = false;
  if (!isScan && typeof input.baselineBfPct === "number") {
    const lo = roundTenth(input.baselineBfPct - MAX_PHOTO_DELTA_PCT);
    const hi = roundTenth(input.baselineBfPct + MAX_PHOTO_DELTA_PCT);
    if (raw < lo) {
      capped = lo;
      clampedToCap = true;
    } else if (raw > hi) {
      capped = hi;
      clampedToCap = true;
    }
  }

  // Scan anchors immediately anchor the trend at the scanned value.
  if (isScan) {
    return { rawBfPct: raw, cappedBfPct: raw, smoothedBfPct: raw, clampedToCap: false };
  }

  const cutoffMs = nowMs - SMOOTHING_WINDOW_DAYS * 86_400_000;
  let weightedSum = capped;
  let totalWeight = 1;

  for (const pt of input.history) {
    const ts = Date.parse(pt.date);
    if (Number.isNaN(ts) || ts < cutoffMs || ts > nowMs) continue;
    const weight = pt.isScanAnchor ? 2 : 1;
    weightedSum += pt.bfPct * weight;
    totalWeight += weight;
  }

  return {
    rawBfPct: raw,
    cappedBfPct: capped,
    smoothedBfPct: roundTenth(weightedSum / totalWeight),
    clampedToCap,
  };
}
