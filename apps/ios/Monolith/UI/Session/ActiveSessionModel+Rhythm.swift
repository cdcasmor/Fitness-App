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

    /// When each logged set was finished (same index as the saved `LoggedSet`).
    var setTimes: [SetTime] {
        exercises.filter { !$0.skipped }.flatMap { ex in
            ex.sets.enumerated().compactMap { i, s in
                guard s.done, let at = s.doneAt else { return nil }
                return SetTime(exerciseId: ex.exerciseId, setIndex: i, doneAt: at)
            }
        }
    }

    /// Shows where each suggestion comes from (D-78).
    @MainActor
    func addSourceNotes(from logs: [WorkoutLog]) {
        let records = logs.map(HistoryMetrics.SessionRecord.init(log:))
        for i in exercises.indices {
            exercises[i].sourceNote = LoadCarry.sourceNote(for: exercises[i].planned, records: records, units: units)
        }
    }

    func rhythmReport(totalRest: Int, longestRest: Int, now: Date = .now) -> SessionRhythm.Report {
        SessionRhythm.report(done: rhythmDone, planned: rhythmPlanned,
                             elapsed: max(0, Int(now.timeIntervalSince(startedAt))),
                             totalRest: totalRest, longestRest: longestRest)
    }
}
