/**
 * Readiness factor Rf_z (F-03/F-10, docs/01_PRD.md, D-35). Pure: no I/O, no clock.
 * iOS aggregates HealthKit into daily scalars and passes them in; this file owns every number.
 */

export type SignalKey = "hrv" | "rhr" | "sleep" | "rpe" | "load";
export type ReadinessState = "READY" | "CALIBRATING" | "UNAVAILABLE";
export type Band = "PEAK" | "READY" | "MODERATE" | "RECOVER";

export const WEIGHTS: Record<SignalKey, number> = {
  hrv: 0.35,
  rhr: 0.15,
  sleep: 0.25,
  rpe: 0.15,
  load: 0.1,
};
export const SD_MIN: Record<SignalKey, number> = { hrv: 5, rhr: 2, sleep: 20, rpe: 0.3, load: 15 };
/** +1 = higher today is better, −1 = lower today is better. */
const DIRECTION: Record<SignalKey, 1 | -1> = { hrv: 1, rhr: -1, sleep: 1, rpe: -1, load: -1 };
const Z_MAX: Record<SignalKey, number> = { hrv: 3, rhr: 3, sleep: 3, rpe: 3, load: 0.5 };
export const MIN_BASELINE_DAYS = 7;
export const BASELINE_WINDOW = 28;
export const STALE_HOURS = 36;
export const MIN_WEIGHT = 0.5;
export const DELOAD_RF = -1.5;
export const SURPLUS_RF = 1.0;
/** D-35: surplus stays off until the user has this many days of readiness data (down-only). */
export const SURPLUS_LOCK_DAYS = 30;

export type SignalInput = {
  /** Today's daily aggregate; undefined = missing. */
  today?: number;
  /** Age of today's value in hours (HRV, RHR, sleep go stale after 36 h). */
  ageHours?: number;
  /** Previous daily aggregates, most recent last; only the last 28 are used. */
  baseline: number[];
};

export type ReadinessInput = Partial<Record<SignalKey, SignalInput>> & {
  healthDenied?: boolean;
  /** Days of readiness data the user has had so far (for the 30-day down-only lock). */
  readinessDays?: number;
};

export type Readiness = {
  state: ReadinessState;
  weight: number;
  rfZ: number;
  score: number | null;
  band: Band | null;
  z: Partial<Record<SignalKey, number>>;
  deload: boolean;
  surplus: boolean;
  reasons: string[];
};

const round2 = (x: number) => Math.round(x * 100 + (x >= 0 ? 1e-9 : -1e-9)) / 100;
const clamp = (x: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, x));

export function zScore(key: SignalKey, today: number, baseline: number[]): number {
  const days = baseline.slice(-BASELINE_WINDOW);
  const mean = days.reduce((a, b) => a + b, 0) / days.length;
  const variance = days.reduce((a, b) => a + (b - mean) ** 2, 0) / days.length;
  const sd = Math.max(Math.sqrt(variance), SD_MIN[key]);
  const z = (DIRECTION[key] * (today - mean)) / sd;
  return round2(clamp(z, -3, Z_MAX[key]));
}

/** D-35: the label follows the displayed integer, so the dial and its word never disagree. */
export function bandForScore(score: number): Band {
  if (score >= 90) return "PEAK";
  if (score >= 64) return "READY";
  if (score >= 54) return "MODERATE";
  return "RECOVER";
}

export function scoreForRf(rfZ: number): number {
  return clamp(Math.floor(75 + 15 * rfZ + 0.5 + 1e-9), 0, 100);
}

/** Composite from already-computed z-scores (the PRD test matrix is written in z terms). */
export function composite(
  z: Partial<Record<SignalKey, number>>,
  opts: {
    healthDenied?: boolean | undefined;
    rpeDays?: number;
    readinessDays?: number | undefined;
  } = {},
): Readiness {
  const keys = (Object.keys(z) as SignalKey[]).filter((k) => z[k] !== undefined);
  const weight = round2(keys.reduce((a, k) => a + WEIGHTS[k], 0));
  const reasons = keys
    .filter((k) => Math.abs(z[k] ?? 0) >= 1)
    .map(
      (k) =>
        `${k.toUpperCase()} ${(z[k] ?? 0) > 0 ? "+" : "−"}${Math.abs(z[k] ?? 0).toFixed(1)} SD`,
    );
  if (weight < MIN_WEIGHT) {
    const unavailable = opts.healthDenied === true && (opts.rpeDays ?? 0) < MIN_BASELINE_DAYS;
    return {
      state: unavailable ? "UNAVAILABLE" : "CALIBRATING",
      weight,
      rfZ: 0,
      score: null,
      band: null,
      z,
      deload: false,
      surplus: false,
      reasons: [],
    };
  }
  const rfZ = round2(keys.reduce((a, k) => a + WEIGHTS[k] * (z[k] ?? 0), 0) / weight);
  const score = scoreForRf(rfZ);
  const unlocked = (opts.readinessDays ?? 0) >= SURPLUS_LOCK_DAYS;
  return {
    state: "READY",
    weight,
    rfZ,
    score,
    band: bandForScore(score),
    z,
    deload: rfZ <= DELOAD_RF,
    surplus: unlocked && rfZ >= SURPLUS_RF && (z.rpe ?? -1) >= 0,
    reasons,
  };
}

/** Full pipeline: cold-start and staleness filters, z-scores, composite. */
export function computeReadiness(input: ReadinessInput): Readiness {
  const z: Partial<Record<SignalKey, number>> = {};
  for (const key of Object.keys(WEIGHTS) as SignalKey[]) {
    const s = input[key];
    if (!s || s.today === undefined || !Number.isFinite(s.today)) continue;
    if (s.baseline.slice(-BASELINE_WINDOW).length < MIN_BASELINE_DAYS) continue;
    const ages = key === "hrv" || key === "rhr" || key === "sleep";
    if (ages && (s.ageHours ?? 0) > STALE_HOURS) continue;
    z[key] = zScore(key, s.today, s.baseline);
  }
  return composite(z, {
    healthDenied: input.healthDenied,
    rpeDays: input.rpe?.baseline.length ?? 0,
    readinessDays: input.readinessDays,
  });
}
