import Foundation

/// Weekly training signals that say something (owner, 22 Dec): hard sets instead of tonnage, and how each lift
/// moved since the last time it was done. Pure; used by Weekly insights and the monthly recap.
enum WeeklyLiftProgress {
    /// Working sets at RPE 7 or harder (about 3 reps or fewer in reserve). Those are the sets that drive growth
    /// (Baz-Valle et al. 2022; Pelland et al. 2026); easy sets don't count. A set logged without RPE (0) counts,
    /// because the app pre-fills the target RPE and only odd imports lack one.
    static let hardSetRpe = 7.0
    /// A best e1RM must move by at least this much to count as better or worse (logging noise).
    static let noiseKg = 0.5

    static func hardSets(_ sets: [LoggedSet]) -> Int {
        sets.filter { $0.reps > 0 && ($0.rpe == 0 || $0.rpe >= hardSetRpe) }.count
    }

    struct LiftChange: Equatable, Sendable {
        let exerciseId: String
        let bestE1rmKg: Double
        /// vs the best e1RM from the most recent earlier session with this lift; nil the first time.
        let changeKg: Double?
    }

    /// Best e1RM per lift in `current`, compared with each lift's most recent earlier session in `earlier`.
    static func changes(current: [HistoryMetrics.SessionRecord],
                        earlier: [HistoryMetrics.SessionRecord]) -> [LiftChange] {
        let now = best(in: current.flatMap(\.sets))
        let byRecency = earlier.sorted { $0.endedAt > $1.endedAt }
        return now.map { id, value in
            let previous = byRecency.lazy.compactMap { best(in: $0.sets.filter { $0.exerciseId == id })[id] }.first
            let change = previous.map { ((value - $0) * 10).rounded() / 10 }
            return LiftChange(exerciseId: id, bestE1rmKg: value, changeKg: change)
        }
        .sorted { $0.bestE1rmKg > $1.bestE1rmKg }
    }

    /// (improved, compared): lifts that beat their previous best by more than the noise, out of those with history.
    static func improved(_ changes: [LiftChange]) -> (improved: Int, compared: Int) {
        let compared = changes.compactMap(\.changeKg)
        return (compared.filter { $0 >= noiseKg }.count, compared.count)
    }

    private static func best(in sets: [LoggedSet]) -> [String: Double] {
        var out: [String: Double] = [:]
        for set in sets {
            let est = HistoryMetrics.estimated1RM(loadKg: set.loadKg, reps: set.reps)
            if est > (out[set.exerciseId] ?? 0) { out[set.exerciseId] = est }
        }
        return out
    }
}
