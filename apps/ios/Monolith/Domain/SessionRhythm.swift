import Foundation

/// How a workout's time splits between lifting and resting (owner, 22 Dec). Lifting time is estimated from reps,
/// because the app doesn't time sets. The "plan" share comes from the session's own rest targets, so the app
/// compares you with your plan rather than with a generic number: on heavy blocks with 3-minute rests, a small
/// lifting share is expected and good. Pure.
enum SessionRhythm {
    /// About 4 s per rep, at least 20 s per set (unrack, brace, rack).
    static func setSeconds(reps: Int) -> Int { max(20, max(0, reps) * 4) }

    struct SetInfo: Equatable, Sendable {
        let reps: Int
        let block: Int
    }

    static func liftingSeconds(_ sets: [SetInfo]) -> Int {
        sets.reduce(0) { $0 + setSeconds(reps: $1.reps) }
    }

    /// Share of elapsed time spent lifting, 0...1.
    static func share(lifting: Int, elapsed: Int) -> Double {
        guard elapsed > 0 else { return 0 }
        return min(1, Double(lifting) / Double(elapsed))
    }

    /// The planned share: all planned sets, with the block's rest after every set but the last.
    static func planShare(_ planned: [SetInfo]) -> Double {
        let lifting = liftingSeconds(planned)
        let rest = planned.dropLast().reduce(0) { $0 + Int(ActiveSessionMetrics.restSeconds(forBlock: $1.block)) }
        return share(lifting: lifting, elapsed: lifting + rest)
    }

    /// Average planned rest across the sets you completed (weights heavy and accessory rests by how many you did).
    static func plannedAverageRest(_ done: [SetInfo]) -> Int {
        let rests = done.dropLast().map { Int(ActiveSessionMetrics.restSeconds(forBlock: $0.block)) }
        return rests.isEmpty ? 0 : rests.reduce(0, +) / rests.count
    }

    struct Report: Equatable, Sendable {
        let liftingShare: Double
        let planShare: Double
        let averageRestSeconds: Int?
        let plannedRestSeconds: Int
        /// Longest single rest this session, when it ran past 8 minutes (a long gap worth knowing about).
        let longGapSeconds: Int?

        var restVerdict: String? {
            guard let avg = averageRestSeconds, plannedRestSeconds > 0 else { return nil }
            let ratio = Double(avg) / Double(plannedRestSeconds)
            if ratio < 0.7 { return "Rests were shorter than planned. Full rests keep heavy sets heavy." }
            if ratio > 1.5 { return "Rests ran long. Use the rest timer to keep the session moving." }
            return "Rests matched the plan."
        }
    }

    static func report(done: [SetInfo], planned: [SetInfo], elapsed: Int, totalRest: Int, longestRest: Int) -> Report {
        let rests = max(0, done.count - 1)
        return Report(
            liftingShare: share(lifting: liftingSeconds(done), elapsed: elapsed),
            planShare: planShare(planned),
            averageRestSeconds: rests > 0 && totalRest > 0 ? totalRest / rests : nil,
            plannedRestSeconds: plannedAverageRest(done),
            longGapSeconds: longestRest > 8 * 60 ? longestRest : nil
        )
    }
}
