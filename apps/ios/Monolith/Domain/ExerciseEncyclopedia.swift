import Foundation
import SwiftData

/// Exercise encyclopedia (owner, 15 Dec): every catalog exercise, filterable by equipment and
/// movement, with the user's best lift. Pure helpers + SwiftData add-to-today action.
enum ExerciseEncyclopedia {
    static func filter(_ all: [Exercise], equipment: Equipment?, pattern: Pattern?, query: String) -> [Exercise] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return all.filter { ex in
            (equipment == nil || ex.equipment == equipment)
                && (pattern == nil || ex.pattern == pattern)
                && (q.isEmpty || ex.name.lowercased().contains(q) || ex.pattern.label.lowercased().contains(q)
                    || ex.equipment.label.lowercased().contains(q))
        }
        .sorted { $0.name < $1.name }
    }

    /// Best estimated 1RM per exercise across all logged sessions (0 = bodyweight / no load).
    static func bests(_ records: [HistoryMetrics.SessionRecord]) -> [String: Double] {
        var out: [String: Double] = [:]
        for set in records.flatMap(\.sets) {
            out[set.exerciseId] = max(out[set.exerciseId] ?? 0, HistoryMetrics.estimated1RM(loadKg: set.loadKg, reps: set.reps))
        }
        return out
    }

    /// Slot for adding an exercise to today's session: appended in accessory block (block 2),
    /// 3 × 8–12 @ RPE 8, weight entered on the first set (NSOD takes over from the next session).
    struct NewSlot: Equatable { let order: Int; let block: Int; let sets: Int; let repMin: Int; let repMax: Int; let rpe: Double }

    static func slotForToday(existingOrders: [Int], existingBlocks: [Int]) -> NewSlot {
        NewSlot(order: (existingOrders.max() ?? -1) + 1, block: 2, sets: 3, repMin: 8, repMax: 12, rpe: 8)
    }

    @MainActor
    static func todaySessionIndex(for profile: Profile) -> Int {
        profile.completedSessions % ProgramSchedule.count
    }

    @MainActor
    static func todayPlanned(for profile: Profile, in context: ModelContext) -> [PlannedExercise] {
        let week = profile.trainingWeek
        let session = todaySessionIndex(for: profile)
        let predicate = #Predicate<PlannedExercise> { $0.weekNumber == week && $0.sessionIndex == session }
        let descriptor = FetchDescriptor(predicate: predicate, sortBy: [SortDescriptor(\.order)])
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Appends `exerciseId` to today's workout (block 2, 3 × 8–12 @ RPE 8). Returns `false` if already present.
    @MainActor
    @discardableResult
    static func addToToday(exerciseId: String, profile: Profile, in context: ModelContext) -> Bool {
        let today = todayPlanned(for: profile, in: context)
        guard !today.contains(where: { $0.exerciseId == exerciseId }) else { return false }

        let session = todaySessionIndex(for: profile)
        let slot = slotForToday(existingOrders: today.map(\.order), existingBlocks: today.map(\.block))
        let row = PlannedExercise(
            weekNumber: profile.trainingWeek, sessionIndex: session, order: slot.order, block: slot.block,
            exerciseId: exerciseId, sets: slot.sets, repMin: slot.repMin, repMax: slot.repMax,
            rpeTarget: slot.rpe
        )
        if let todayDay = today.first?.day {
            row.day = todayDay
            todayDay.exercises.append(row)
        }
        context.insert(row)
        try? context.save()
        return true
    }
}
