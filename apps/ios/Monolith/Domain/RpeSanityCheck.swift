import Foundation

/// Non-blocking RPE sanity check (Feedback #15, docs/25_AUTOREGULATION.md):
/// flags physiologically implausible implied e1RM jumps/drops compared to the previous set
/// or the user's last logged session, without ever silently overwriting logged inputs.
enum RpeSanityCheck {
    /// Intra-session e1RM jump threshold (+10% in one set at reported RPE).
    static let intraSessionJumpThreshold = 0.10
    /// Intra-session e1RM drop threshold (-15% sudden drop in one set).
    static let intraSessionDropThreshold = -0.15
    /// Inter-session e1RM jump threshold (+15% vs last logged session's best e1RM).
    static let interSessionJumpThreshold = 0.15

    /// Evaluates a completed set at `index` against the prior completed weighted set (intra-session)
    /// and optionally the last logged session's best e1RM (inter-session, in the same display units).
    static func evaluate(
        rows: [SetAutofill.Row],
        completed index: Int,
        previousSessionE1rm: Double? = nil,
        unitLabel: String = "kg"
    ) -> String? {
        guard rows.indices.contains(index) else { return nil }
        let cur = rows[index]
        guard let load = cur.load, load > 0, cur.reps > 0, cur.rpe > 0 else { return nil }
        let curE1rm = SetAutofill.e1rm(load: load, reps: cur.reps, rpe: cur.rpe)

        if let prevIdx = rows[..<index].lastIndex(where: {
            $0.done && ($0.load ?? 0) > 0 && $0.reps > 0 && $0.rpe > 0
        }), let prevLoad = rows[prevIdx].load {
            let prev = rows[prevIdx]
            let prevE1rm = SetAutofill.e1rm(load: prevLoad, reps: prev.reps, rpe: prev.rpe)
            if prevE1rm > 0 {
                let delta = (curE1rm - prevE1rm) / prevE1rm
                let pct = Int((delta * 100).rounded())
                if delta >= intraSessionJumpThreshold {
                    return "Check RPE or weight: +\(pct)% est. 1RM jump vs Set \(prevIdx + 1) (\(Int(prevE1rm.rounded())) → \(Int(curE1rm.rounded())) \(unitLabel)). Was Set \(prevIdx + 1) easier or this set harder?"
                }
                if delta <= intraSessionDropThreshold {
                    return "Check RPE or weight: \(pct)% est. 1RM drop vs Set \(prevIdx + 1) (\(Int(prevE1rm.rounded())) → \(Int(curE1rm.rounded())) \(unitLabel)). Double-check your logged weight or RPE."
                }
            }
        }

        if let prevSession = previousSessionE1rm, prevSession > 0 {
            let delta = (curE1rm - prevSession) / prevSession
            if delta >= interSessionJumpThreshold {
                let pct = Int((delta * 100).rounded())
                return "Check RPE or weight: +\(pct)% est. 1RM above your last session (\(Int(prevSession.rounded())) → \(Int(curE1rm.rounded())) \(unitLabel))."
            }
        }

        return nil
    }

    /// Best RIR-adjusted e1RM (in kg) from the most recent completed session containing `exerciseId`.
    static func lastSessionE1rmKg(for exerciseId: String, in logs: [WorkoutLog]) -> Double? {
        let sorted = logs.sorted { $0.endedAt > $1.endedAt }
        for log in sorted {
            let matching = log.sets.filter { $0.exerciseId == exerciseId && $0.loadKg > 0 && $0.reps > 0 }
            guard !matching.isEmpty else { continue }
            return matching.map {
                let rpe = $0.rpe > 0 ? $0.rpe : 8.5
                return SetAutofill.e1rm(load: $0.loadKg, reps: $0.reps, rpe: rpe)
            }.max()
        }
        return nil
    }
}
