import Foundation

/// Feeds SessionRhythm from the live workout (completed and planned sets with their block).
extension ActiveSessionModel {
    var rhythmDone: [SessionRhythm.SetInfo] {
        exercises.flatMap { ex in
            ex.sets.filter(\.done).map { SessionRhythm.SetInfo(reps: Int($0.reps) ?? 0, block: ex.planned.block) }
        }
    }

    var rhythmPlanned: [SessionRhythm.SetInfo] {
        exercises.filter { !$0.skipped }.flatMap { ex in
            ex.sets.map { SessionRhythm.SetInfo(reps: Int($0.reps) ?? ex.planned.repsTarget, block: ex.planned.block) }
        }
    }

    func rhythmReport(totalRest: Int, longestRest: Int, now: Date = .now) -> SessionRhythm.Report {
        SessionRhythm.report(done: rhythmDone, planned: rhythmPlanned,
                             elapsed: max(0, Int(now.timeIntervalSince(startedAt))),
                             totalRest: totalRest, longestRest: longestRest)
    }
}
