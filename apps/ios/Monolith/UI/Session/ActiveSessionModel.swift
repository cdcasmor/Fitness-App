import Foundation
import Observation

/// In-progress workout state (drafts are written to SwiftData only when the workout ends).
@Observable
final class ActiveSessionModel: Identifiable {
    struct SetDraft: Identifiable {
        let id = UUID()
        var load: String
        var reps: String
        var rpe: Double
        var done = false
    }

    struct ExerciseDraft: Identifiable {
        let id = UUID()
        let planned: PlannedExercise
        var exerciseId: String
        var sets: [SetDraft]
        var swapPermanent = false
    }

    let id = UUID()
    let label: String
    let weekNumber: Int
    let sessionIndex: Int
    let startedAt = Date()
    let soreness: Soreness
    let mobility: Bool
    var exercises: [ExerciseDraft]

    init(label: String, planned: [PlannedExercise], soreness: Soreness, mobility: Bool,
         weekNumber: Int? = nil, sessionIndex: Int? = nil) {
        self.label = label
        self.weekNumber = weekNumber ?? planned.first?.weekNumber ?? 1
        self.sessionIndex = sessionIndex ?? planned.first?.sessionIndex ?? 0
        self.soreness = soreness
        self.mobility = mobility
        exercises = planned.map { p in
            let load = p.loadKg > 0 ? Format.kg(p.loadKg) : ""
            return ExerciseDraft(planned: p, exerciseId: p.exerciseId,
                                 sets: (0..<p.sets).map { _ in SetDraft(load: load, reps: "\(p.repsTarget)", rpe: p.rpeTarget) })
        }
    }

    var completedSets: Int { exercises.reduce(0) { $0 + $1.sets.filter(\.done).count } }

    func logged(for index: Int) -> [LoggedSet] {
        let ex = exercises[index]
        return ex.sets.enumerated().compactMap { i, s in
            guard s.done, let load = Double(s.load.replacingOccurrences(of: ",", with: ".")),
                  let reps = Int(s.reps) else { return nil }
            return LoggedSet(exerciseId: ex.exerciseId, setIndex: i, loadKg: load, reps: reps, rpe: s.rpe)
        }
    }
}
