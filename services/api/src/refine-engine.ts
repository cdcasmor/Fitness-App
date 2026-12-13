/**
 * Pure deterministic NSOD delta rules for AI2 Refine (F-11).
 * Pain/soreness text ALWAYS maps to swap or load/volume reduction — never progression.
 */
import { EQUIPMENT_INCREMENT_KG, roundToIncrement } from "@monolith/nsod";
import {
  type RefineDiffItem,
  type RefineIntent,
  type RefineProgramSlot,
  type RefineRequest,
  type RefineResponse,
  RefineResponseSchema,
} from "@monolith/schemas";

const PAIN_REGEX =
  /\b(pain|painful|hurt|hurts|ache|aching|sore|soreness|injur\w*|tweak\w*|strain\w*|sharp|pinch\w*|tender)\b/i;

const SWAP_ALTS: Record<string, { id: string; equipment: RefineProgramSlot["equipment"] }[]> = {
  bench_bb: [
    { id: "bench_db", equipment: "dumbbell" },
    { id: "chest_press_m", equipment: "machine" },
    { id: "pushup", equipment: "bodyweight" },
  ],
  squat_bb: [
    { id: "leg_press", equipment: "machine" },
    { id: "goblet_db", equipment: "dumbbell" },
  ],
  deadlift_bb: [
    { id: "rdl_db", equipment: "dumbbell" },
    { id: "rdl_bb", equipment: "barbell" },
  ],
  rdl_bb: [{ id: "rdl_db", equipment: "dumbbell" }],
  ohp_bb: [{ id: "ohp_db", equipment: "dumbbell" }],
  row_bb: [
    { id: "row_cable", equipment: "cable" },
    { id: "row_db", equipment: "dumbbell" },
  ],
};

export function applyRefineIntent(req: RefineRequest, rawIntent: RefineIntent): RefineResponse {
  const hasSafety = rawIntent.safety_flag !== "none" || PAIN_REGEX.test(req.text);
  const safeFlag: RefineIntent["safety_flag"] = hasSafety
    ? rawIntent.safety_flag === "injury"
      ? "injury"
      : "pain"
    : "none";

  let action = rawIntent.action;
  if (
    hasSafety &&
    (action === "increase_volume" || action === "add_focus" || action === "add_modality")
  ) {
    action = "swap";
  }
  const intent: RefineIntent = { ...rawIntent, action, safety_flag: safeFlag };
  const safetyNotice = hasSafety
    ? "Pain or soreness noted — only safe swaps or reductions are proposed. If symptoms persist or feel sharp, stop and consult a qualified professional."
    : null;

  if (intent.confidence < 0.6 && !hasSafety) {
    return RefineResponseSchema.parse({
      intent,
      status: "clarify",
      safetyNotice,
      clarifyingChips: [
        "Reduce weekly volume (-1 set)",
        "Lower working weight (-5%)",
        "Swap an exercise",
        "Add focus to a muscle group",
      ],
      diffs: [],
    });
  }

  const targets = intent.targets.map((t) => t.toLowerCase());
  const matched = req.slots.filter((s) =>
    intent.scope === "program"
      ? true
      : targets.some(
          (t) => s.exerciseId.toLowerCase().includes(t) || t.includes(s.exerciseId.toLowerCase()),
        ),
  );
  const activeSlots = matched.length > 0 ? matched : req.slots.slice(0, 3);
  const diffs: RefineDiffItem[] = [];

  for (const slot of activeSlots) {
    let newExerciseId = slot.exerciseId;
    let setsAfter = slot.sets;
    let loadAfterKg = slot.loadKg;
    let summary = "";
    const inc = EQUIPMENT_INCREMENT_KG[slot.equipment];

    if (intent.action === "swap") {
      const alt = (SWAP_ALTS[slot.exerciseId] ?? []).find((a) =>
        req.ownedEquipment.includes(a.equipment),
      );
      if (alt) {
        newExerciseId = alt.id;
        summary = `Swap ${slot.exerciseId} → ${alt.id} (${hasSafety ? "pain-safe" : "requested"}).`;
      } else {
        loadAfterKg =
          slot.loadKg > 0 ? Math.min(slot.loadKg, roundToIncrement(slot.loadKg * 0.9, inc)) : 0;
        summary = `Hold exercise and lower load to ${loadAfterKg} kg (−10%).`;
      }
    } else if (intent.action === "reduce_volume" || intent.action === "add_modality") {
      setsAfter = Math.max(2, slot.sets - 1);
      summary = `Reduce sets ${slot.sets} → ${setsAfter}.`;
    } else if (intent.action === "reduce_load") {
      const pct = Math.min(0.15, 0.05 * intent.magnitude);
      loadAfterKg =
        slot.loadKg > 0 ? Math.min(slot.loadKg, roundToIncrement(slot.loadKg * (1 - pct), inc)) : 0;
      summary = `Reduce load ${slot.loadKg} → ${loadAfterKg} kg (−${Math.round(pct * 100)}%).`;
    } else if (
      !hasSafety &&
      (intent.action === "increase_volume" || intent.action === "add_focus")
    ) {
      setsAfter = Math.min(5, slot.sets + (intent.magnitude >= 2 ? 2 : 1));
      summary = `Increase sets ${slot.sets} → ${setsAfter}.`;
    }

    if (
      newExerciseId !== slot.exerciseId ||
      setsAfter !== slot.sets ||
      loadAfterKg !== slot.loadKg
    ) {
      diffs.push({
        sessionIndex: slot.sessionIndex,
        order: slot.order,
        exerciseId: slot.exerciseId,
        newExerciseId,
        setsBefore: slot.sets,
        setsAfter,
        loadBeforeKg: slot.loadKg,
        loadAfterKg,
        summary,
      });
    }
  }

  return RefineResponseSchema.parse({
    intent,
    status: "ready",
    safetyNotice,
    clarifyingChips: [],
    diffs,
  });
}
