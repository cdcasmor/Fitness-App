import Foundation

extension ActiveSessionModel {
    /// Display name of the expanded exercise (falls back to the first exercise) for rest-end reminders.
    func exerciseName(for expandedExerciseId: UUID?) -> String {
        let draft = exercises.first(where: { $0.id == expandedExerciseId }) ?? exercises.first
        guard let draft else { return "" }
        return ExerciseCatalog.exercise(draft.exerciseId)?.name ?? draft.exerciseId
    }

    /// The set the lifter does next: the open exercise's first unfinished set, else the next unfinished exercise.
    /// One answer for the rest alert, Live Activity and watch, so they never disagree (tester bug, 17 Dec).
    func nextSet(after currentId: UUID?) -> (exerciseIndex: Int, setNumber: Int, totalSets: Int)? {
        let candidates = exercises.indices.filter { exercises[$0].id == currentId }
            + exercises.indices.filter { exercises[$0].id != currentId }
        for i in candidates where !exercises[i].skipped {
            if let s = exercises[i].sets.firstIndex(where: { !$0.done }) {
                return (i, s + 1, exercises[i].sets.count)
            }
        }
        return nil
    }

    /// "Deadlift · set 1 of 3", or "" when everything is done.
    func nextSetText(after currentId: UUID?) -> String {
        guard let next = nextSet(after: currentId) else { return "" }
        let id = exercises[next.exerciseIndex].exerciseId
        return "\(ExerciseCatalog.exercise(id)?.name ?? id) · set \(next.setNumber) of \(next.totalSets)"
    }
}
