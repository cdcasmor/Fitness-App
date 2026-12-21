import Foundation

/// In-session next-set suggestions (M1, docs/25_AUTOREGULATION.md).
/// Typing a weight copies it down; finishing a set autoregulates later untouched rows.
/// Sets the user already touched or finished are never overwritten. Suggestions only; NSOD owns progression.
enum SetAutofill {
    /// Estimated 1RM from a set with reps-in-reserve (RIR = 10 − RPE): load × (1 + (reps + RIR) / 30).
    static func e1rm(load: Double, reps: Int, rpe: Double) -> Double {
        load * (1 + (Double(reps) + max(0, 10 - rpe)) / 30)
    }

    /// Load for `reps` at `rpe` given an estimated 1RM, rounded to the equipment increment.
    static func load(e1rm: Double, reps: Int, rpe: Double, increment: Double) -> Double {
        let raw = e1rm / (1 + (Double(reps) + max(0, 10 - rpe)) / 30)
        return roundLoad(raw, increment: increment)
    }

    struct Row: Equatable {
        var load: Double?
        var reps: Int
        var rpe: Double
        var done: Bool
        var touched: Bool
    }

    struct Prescription: Equatable {
        var repMin: Int
        var repMax: Int
        var repsTarget: Int
        var rpeTarget: Double

        /// Strength-biased blocks (3–6 reps) return to target range when actuals beat repMax.
        var isStrengthRange: Bool { repMax > 0 && repMax <= 6 }

        var strengthReturnReps: Int {
            let clamped = max(repMin, min(repMax, repsTarget))
            if clamped == repMin && repMax > repMin {
                return (repMin + repMax + 1) / 2
            }
            return clamped
        }
    }

    struct Outcome: Equatable {
        var rows: [Row]
        /// One-line explanation shown when the next untouched set's load or reps changed.
        var note: String?
    }

    /// After the weight of row `i` changed: copy it to later rows the user hasn't touched.
    static func copyLoadDown(_ rows: [Row], from i: Int) -> [Row] {
        guard rows.indices.contains(i), let load = rows[i].load else { return rows }
        var out = rows
        for j in rows.indices where j > i && !out[j].done && !out[j].touched { out[j].load = load }
        return out
    }

    /// Compatibility wrapper returning only updated rows (used by legacy callers/tests).
    static func afterCompletion(
        _ rows: [Row],
        completed i: Int,
        increment: Double,
        prescription: Prescription? = nil
    ) -> [Row] {
        afterCompletionWithNote(rows, completed: i, increment: increment, prescription: prescription).rows
    }

    /// Hybrid in-session autoregulation (docs/25_AUTOREGULATION.md):
    /// - Strength (`repMax <= 6`) beating `repMax`: return to prescribed strength range and raise load from e1RM.
    /// - Hypertrophy/accessories (`repMax > 6`) or within range: keep actual reps (double progression).
    /// - Fatigue drift: +0.5 RPE above target is tolerated without lowering load.
    /// - RPE miss >= 1.0: nudge load by up to ±2 equipment increments (~3%/RPE when increment == 0).
    static func afterCompletionWithNote(
        _ rows: [Row],
        completed i: Int,
        increment: Double,
        prescription: Prescription? = nil
    ) -> Outcome {
        guard rows.indices.contains(i), rows[i].reps > 0 else { return Outcome(rows: rows, note: nil) }
        let done = rows[i]
        var out = rows
        var firstNote: String?

        for j in rows.indices where j > i && !out[j].done && !out[j].touched {
            let targetRpe = out[j].rpe > 0 ? out[j].rpe : (prescription?.rpeTarget ?? 8.0)
            let actualRpe = done.rpe > 0 ? done.rpe : targetRpe

            guard let load = done.load, load > 0 else {
                // Bodyweight: copy reps only.
                out[j].reps = done.reps
                continue
            }

            if let p = prescription, p.isStrengthRange, done.reps > p.repMax {
                let targetReps = p.strengthReturnReps
                let est = e1rm(load: load, reps: done.reps, rpe: actualRpe)
                let ideal = Self.load(e1rm: est, reps: targetReps, rpe: targetRpe, increment: increment)
                let maxJump = increment > 0 ? max(3 * increment, load * 0.15) : load * 0.15
                let capped = min(ideal, roundLoad(load + maxJump, increment: increment))
                let nextLoad = max(load, capped)
                out[j].reps = targetReps
                out[j].load = nextLoad
                if firstNote == nil {
                    firstNote = "\(done.reps) reps @ \(Format.kg(actualRpe)) → est. 1RM \(Int(est.rounded())) kg → next: \(Format.kg(nextLoad)) kg × \(targetReps) @ \(Format.kg(targetRpe)) to stay in your strength range."
                }
            } else {
                out[j].reps = done.reps
                let delta = actualRpe - targetRpe
                // Tolerate +0.5 RPE fatigue drift at a fixed load.
                let nextLoad: Double
                if delta >= 0 && delta <= 0.5 {
                    nextLoad = load
                } else if increment > 0 {
                    let rawSteps = delta > 0 ? delta.rounded() : delta.rounded()
                    let steps = min(2.0, max(-2.0, rawSteps))
                    nextLoad = max(0, roundLoad(load - steps * increment, increment: increment))
                } else {
                    let pct = min(0.10, max(-0.10, -delta * 0.03))
                    nextLoad = max(0, roundLoad(load * (1 + pct), increment: 0))
                }
                out[j].load = nextLoad
                if firstNote == nil && nextLoad != load {
                    let reason = delta > 0 ? "to manage fatigue" : "to match target effort"
                    firstNote = "RPE \(Format.kg(actualRpe)) vs \(Format.kg(targetRpe)) target → next: \(Format.kg(nextLoad)) kg × \(done.reps) \(reason)."
                }
            }
        }
        return Outcome(rows: out, note: firstNote)
    }

    private static func roundLoad(_ value: Double, increment: Double) -> Double {
        if increment > 0 { return Rounding.nearest(value, increment: increment) }
        return value >= 20 ? value.rounded() : (value * 2).rounded() / 2
    }
}

extension ActiveSessionModel.ExerciseDraft {
    /// Single source of truth for load copy-down and post-completion autoregulation across all 4 paths (M1).
    mutating func autofill(after i: Int, completed: Bool, previousSessionE1rm: Double? = nil, unitLabel: String = "kg") {
        let rows = sets.map {
            SetAutofill.Row(load: Double($0.load.replacingOccurrences(of: ",", with: ".")),
                            reps: Int($0.reps) ?? 0, rpe: $0.rpe, done: $0.done, touched: $0.touched)
        }
        let inc = ExerciseCatalog.exercise(exerciseId)?.equipment.incrementKg ?? 0
        let out: [SetAutofill.Row]
        if completed {
            let rx = SetAutofill.Prescription(repMin: planned.repMin, repMax: planned.repMax,
                                              repsTarget: planned.repsTarget, rpeTarget: planned.rpeTarget)
            let outcome = SetAutofill.afterCompletionWithNote(rows, completed: i, increment: inc, prescription: rx)
            out = outcome.rows
            autofillNote = outcome.note
            rpeWarning = RpeSanityCheck.evaluate(rows: rows, completed: i,
                                                 previousSessionE1rm: previousSessionE1rm,
                                                 unitLabel: unitLabel)
        } else {
            out = SetAutofill.copyLoadDown(rows, from: i)
        }
        for j in out.indices where out[j] != rows[j] {
            sets[j].load = out[j].load.map(Format.kg) ?? sets[j].load
            if out[j].reps != rows[j].reps, out[j].reps > 0 { sets[j].reps = "\(out[j].reps)" }
        }
    }
}
