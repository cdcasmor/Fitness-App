import Foundation

/// Fills the remaining sets of an exercise from what the user just entered (Cesar, 15 Dec):
/// typing a weight copies it down; finishing a set re-estimates later sets from its reps + RPE.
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

    /// After row `i` was completed: later untouched rows get the load that hits their reps at their target RPE.
    static func afterCompletion(_ rows: [Row], completed i: Int, increment: Double) -> [Row] {
        guard rows.indices.contains(i), let load = rows[i].load, load > 0, rows[i].reps > 0 else { return rows }
        let max1 = e1rm(load: load, reps: rows[i].reps, rpe: rows[i].rpe)
        var out = rows
        for j in rows.indices where j > i && !out[j].done && !out[j].touched {
            out[j].load = self.load(e1rm: max1, reps: out[j].reps, rpe: out[j].rpe, increment: increment)
        }
        return out
    }
}
