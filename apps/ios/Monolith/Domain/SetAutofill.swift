import Foundation

/// In-session next-set suggestions (M1, docs/25_AUTOREGULATION.md).
/// Typing a weight copies it down and adjusts untouched reps; finishing a set autoregulates later untouched rows.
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

    /// Suggested reps to hold target `rpe` at `load` given an estimated 1RM (Feedback #16).
    static func reps(e1rm: Double, load: Double, rpe: Double, minReps: Int = 1, maxReps: Int = 30) -> Int {
        guard load > 0, e1rm > 0 else { return minReps }
        let raw = 30 * (e1rm / load - 1) - max(0, 10 - rpe)
        return max(minReps, min(maxReps, Int(raw.rounded())))
    }

    struct Row: Equatable {
        var load: Double?
        var reps: Int
        var rpe: Double
        var done: Bool
        var touched: Bool
        var repsTouched: Bool = false
    }

    struct Prescription: Equatable {
        var repMin: Int
        var repMax: Int
        var repsTarget: Int
        var rpeTarget: Double

        var isStrengthRange: Bool { repMax > 0 && repMax <= 6 }

        var strengthReturnReps: Int {
            let clamped = max(repMin, min(repMax, repsTarget))
            return clamped == repMin && repMax > repMin ? (repMin + repMax + 1) / 2 : clamped
        }
    }

    struct Outcome: Equatable {
        var rows: [Row]
        var note: String?
    }

    /// After the weight of row `i` changed: copy it to later rows the user hasn't touched.
    static func copyLoadDown(_ rows: [Row], from i: Int) -> [Row] {
        guard rows.indices.contains(i), let load = rows[i].load else { return rows }
        var out = rows
        for j in rows.indices where j > i && !out[j].done && !out[j].touched { out[j].load = load }
        return out
    }

    /// Live bidirectional weight → reps adjustment (Feedback #16): copies edited weight down to untouched sets
    /// and recalculates reps on row `i` and copied rows to keep estimated RPE stable, never touching `repsTouched`.
    static func adjustForWeightEdit(
        _ rows: [Row],
        edited i: Int,
        prescription: Prescription? = nil,
        referenceE1rm: Double? = nil
    ) -> [Row] {
        var out = copyLoadDown(rows, from: i)
        guard rows.indices.contains(i), let newLoad = out[i].load, newLoad > 0 else { return out }

        let fallbackRpe = prescription?.rpeTarget ?? 8.5
        let anchorE1rm: Double? = {
            if let lastDone = rows.last(where: { $0.done && ($0.load ?? 0) > 0 && $0.reps > 0 }),
               let doneLoad = lastDone.load {
                let doneRpe = lastDone.rpe > 0 ? lastDone.rpe : fallbackRpe
                return e1rm(load: doneLoad, reps: lastDone.reps, rpe: doneRpe)
            }
            return referenceE1rm
        }()
        guard let anchor = anchorE1rm, anchor > 0 else { return out }

        let minBound = max(1, (prescription?.repMin ?? 1) - 2)
        let maxBound = min(30, (prescription?.repMax ?? 24) + 6)
        for k in out.indices where k >= i && !out[k].done && !out[k].repsTouched {
            if k > i && rows[k].touched { continue }
            guard let rowLoad = out[k].load, rowLoad > 0 else { continue }
            let targetRpe = out[k].rpe > 0 ? out[k].rpe : fallbackRpe
            out[k].reps = Self.reps(e1rm: anchor, load: rowLoad, rpe: targetRpe, minReps: minBound, maxReps: maxBound)
        }
        return out
    }

    static func afterCompletion(
        _ rows: [Row], completed i: Int, increment: Double, prescription: Prescription? = nil
    ) -> [Row] {
        afterCompletionWithNote(rows, completed: i, increment: increment, prescription: prescription).rows
    }

    static func afterCompletionWithNote(
        _ rows: [Row], completed i: Int, increment: Double,
        prescription: Prescription? = nil, unitLabel: String = "kg"
    ) -> Outcome {
        guard rows.indices.contains(i), rows[i].reps > 0 else { return Outcome(rows: rows, note: nil) }
        let done = rows[i]
        var out = rows
        var firstNote: String?

        for j in rows.indices where j > i && !out[j].done && !out[j].touched {
            let targetRpe = out[j].rpe > 0 ? out[j].rpe : (prescription?.rpeTarget ?? 8.0)
            let actualRpe = done.rpe > 0 ? done.rpe : targetRpe
            guard let load = done.load, load > 0 else { out[j].reps = done.reps; continue }

            if let p = prescription, p.isStrengthRange, done.reps > p.repMax {
                let targetReps = p.strengthReturnReps
                let est = e1rm(load: load, reps: done.reps, rpe: actualRpe)
                let ideal = Self.load(e1rm: est, reps: targetReps, rpe: targetRpe, increment: increment)
                let maxJump = increment > 0 ? max(3 * increment, load * 0.15) : load * 0.15
                let nextLoad = max(load, min(ideal, roundLoad(load + maxJump, increment: increment)))
                out[j].reps = targetReps
                out[j].load = nextLoad
                if firstNote == nil {
                    firstNote = "\(done.reps) reps @ \(Format.kg(actualRpe)) → est. 1RM \(Int(est.rounded())) \(unitLabel) → next: \(Format.kg(nextLoad)) \(unitLabel) × \(targetReps) @ \(Format.kg(targetRpe)) to stay in your strength range."
                }
            } else {
                out[j].reps = done.reps
                let delta = actualRpe - targetRpe
                let nextLoad: Double
                if abs(delta) < 1.0 {
                    // Within a point of target (incl. +0.5 fatigue drift): keep the load (docs/25 §3).
                    nextLoad = load
                } else if increment > 0 {
                    let steps = min(2.0, max(-2.0, delta.rounded()))
                    nextLoad = max(0, roundLoad(load - steps * increment, increment: increment))
                } else {
                    let pct = min(0.10, max(-0.10, -delta * 0.03))
                    nextLoad = max(0, roundLoad(load * (1 + pct), increment: 0))
                }
                out[j].load = nextLoad
                if firstNote == nil && nextLoad != load {
                    let reason = delta > 0 ? "to manage fatigue" : "to match target effort"
                    firstNote = "RPE \(Format.kg(actualRpe)) vs \(Format.kg(targetRpe)) target → next: \(Format.kg(nextLoad)) \(unitLabel) × \(done.reps) \(reason)."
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
    /// Single source of truth for load copy-down, weight→rep adjustment, and post-completion autoregulation (M1/#15/#16).
    mutating func autofill(after i: Int, completed: Bool, previousSessionE1rm: Double? = nil, units: Units = .metric) {
        let rows = sets.map {
            SetAutofill.Row(load: Double($0.load.replacingOccurrences(of: ",", with: ".")),
                            reps: Int($0.reps) ?? 0, rpe: $0.rpe, done: $0.done,
                            touched: $0.touched, repsTouched: $0.repsTouched)
        }
        let incKg = ExerciseCatalog.exercise(exerciseId)?.equipment.incrementKg ?? 0
        let inc = incKg > 0 ? WeightDisplay.step(incrementKg: incKg, units: units) : 0
        let unitLabel = WeightDisplay.shortLabel(units)
        let rx = SetAutofill.Prescription(repMin: planned.repMin, repMax: planned.repMax,
                                          repsTarget: planned.repsTarget, rpeTarget: planned.rpeTarget)
        let out: [SetAutofill.Row]
        if completed {
            let outcome = SetAutofill.afterCompletionWithNote(
                rows, completed: i, increment: inc, prescription: rx, unitLabel: unitLabel
            )
            out = outcome.rows
            autofillNote = outcome.note
            let prevE1rm = previousSessionE1rm.map { WeightDisplay.fromKg($0, units: units) }
            rpeWarning = RpeSanityCheck.evaluate(rows: rows, completed: i,
                                                 previousSessionE1rm: prevE1rm, unitLabel: unitLabel)
        } else {
            let plannedLoad = planned.loadKg > 0 ? WeightDisplay.fromKg(planned.loadKg, units: units) : 0
            let plannedE1rm = plannedLoad > 0
                ? SetAutofill.e1rm(load: plannedLoad, reps: planned.repsTarget, rpe: planned.rpeTarget) : nil
            out = SetAutofill.adjustForWeightEdit(rows, edited: i, prescription: rx, referenceE1rm: plannedE1rm)
        }
        for j in out.indices where out[j] != rows[j] {
            sets[j].load = out[j].load.map(Format.kg) ?? sets[j].load
            if out[j].reps != rows[j].reps, out[j].reps > 0 { sets[j].reps = "\(out[j].reps)" }
        }
    }
}
