import Foundation

/// Reduces logged sets for one exercise to the NSOD input (docs/05 §1; A1: reps = worst set).
enum SessionSummary {
    struct Performance: Equatable {
        let sets: Int
        let reps: Int
        let loadKg: Double
        let avgRpe: Double
    }

    static func performance(of sets: [LoggedSet]) -> Performance? {
        guard !sets.isEmpty else { return nil }
        let reps = sets.map(\.reps).min() ?? 0
        let load = sets.map(\.loadKg).max() ?? 0
        let rpe = sets.map(\.rpe).reduce(0, +) / Double(sets.count)
        return Performance(sets: sets.count, reps: reps, loadKg: load, avgRpe: (rpe * 10).rounded() / 10)
    }
}
