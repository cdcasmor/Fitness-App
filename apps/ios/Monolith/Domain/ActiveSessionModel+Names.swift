import Foundation

extension ActiveSessionModel {
    /// Display name of the expanded exercise (falls back to the first exercise) for rest-end reminders.
    func exerciseName(for expandedExerciseId: UUID?) -> String {
        let draft = exercises.first(where: { $0.id == expandedExerciseId }) ?? exercises.first
        guard let draft else { return "" }
        return ExerciseCatalog.exercise(draft.exerciseId)?.name ?? draft.exerciseId
    }
}
