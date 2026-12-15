import Foundation

/// Exercise encyclopedia (Cesar, 15 Dec): every catalog exercise, filterable by equipment and
/// movement, with the user's best lift. Pure; the UI only renders.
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

    /// Slot for adding an exercise to today's session: after the last exercise, accessory block,
    /// 3 × 8–12 @ RPE 8, weight entered on the first set (NSOD takes over from the next session).
    struct NewSlot: Equatable { let order: Int; let block: Int; let sets: Int; let repMin: Int; let repMax: Int; let rpe: Double }

    static func slotForToday(existingOrders: [Int], existingBlocks: [Int]) -> NewSlot {
        NewSlot(order: (existingOrders.max() ?? -1) + 1, block: max(2, existingBlocks.max() ?? 2),
                sets: 3, repMin: 8, repMax: 12, rpe: 8)
    }
}
