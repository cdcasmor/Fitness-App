import Foundation

/// Fills the remaining sets of an exercise from what the user just entered (owner, 15 & 17 Dec):
/// typing a weight copies it down; finishing a set copies its weight and reps down, with RPE nudging the weight.
/// Sets the user already touched or finished are never overwritten. Suggestions only; NSOD is untouched.
enum SetAutofill {
    /// Estimated 1RM from a set with reps-in-reserve (RIR = 10 − RPE): load × (1 + (reps + RIR) / 30).
    static func e1rm(load: Double, reps: Int, rpe: Double) -> Double {
        load * (1 + (Double(reps) + max(0, 10 - rpe)) / 30)
    }

    /// Load for `reps` at `rpe` given an estimated 1RM, rounded to the equipment increment.
    static func load(e1rm: Double, reps: Int, rpe: Double, increment: Double) -> Double {
        let raw = e1rm / (1 + (Double(reps) + max(0, 10 - rpe)) / 30)
        return increment > 0 ? Rounding.nearest(raw, increment: increment) : raw.rounded()
    }

    struct Row: Equatable {
        var load: Double?
        var reps: Int
        var rpe: Double
        var done: Bool
        var touched: Bool
    }

    /// After the weight of row `i` changed: copy it to later rows the user hasn't touched.
    static func copyLoadDown(_ rows: [Row], from i: Int) -> [Row] {
        guard rows.indices.contains(i), let load = rows[i].load else { return rows }
        var out = rows
        for j in rows.indices where j > i && !out[j].done && !out[j].touched { out[j].load = load }
        return out
    }

    /// After row `i` was completed (tester feedback, 17 Dec): later untouched rows copy what was actually done,
    /// weight and reps. RPE then nudges the weight only: each full point above that row's target RPE is one
    /// increment lighter, each point below one heavier (at most 2 steps). Reps never change by themselves.
    static func afterCompletion(_ rows: [Row], completed i: Int, increment: Double) -> [Row] {
        guard rows.indices.contains(i), rows[i].reps > 0 else { return rows }
        let done = rows[i]
        var out = rows
        for j in rows.indices where j > i && !out[j].done && !out[j].touched {
            out[j].reps = done.reps
            guard let load = done.load, load > 0 else { continue } // bodyweight: reps only
            let steps = min(2, max(-2, (done.rpe - out[j].rpe).rounded()))
            let next = max(0, load - steps * increment)
            out[j].load = increment > 0 ? Rounding.nearest(next, increment: increment) : next
        }
        return out
    }
}
