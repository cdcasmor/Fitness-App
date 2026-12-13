import Foundation

/// Mid-workout swap (F-33, D-33): same movement pattern + owned equipment, no AI, works offline.
enum SwapEstimator {
    /// Rough load ratios vs a barbell for the same pattern. Dumbbell values are per hand.
    static func factor(_ e: Equipment) -> Double {
        switch e {
        case .barbell: 1.0
        case .dumbbell: 0.34
        case .machine: 1.1
        case .cable: 0.8
        case .bodyweight: 0
        }
    }

    static func alternatives(for current: Exercise, owned: Set<Equipment>) -> [Exercise] {
        ExerciseCatalog.all.filter {
            $0.pattern == current.pattern && $0.id != current.id && owned.contains($0.equipment)
        }
    }

    /// Estimated starting load for the swap, rounded to the new equipment's increment.
    /// Shown greyed and editable; the user confirms before the first set.
    static func estimateLoad(_ loadKg: Double, from: Equipment, to: Equipment) -> Double {
        let f = factor(from)
        guard f > 0, to != .bodyweight else { return 0 }
        return Rounding.nearest(loadKg * factor(to) / f, increment: to.incrementKg)
    }
}

enum Rounding {
    /// Nearest increment, halves up, tolerant of float noise (matches packages/nsod).
    static func nearest(_ kg: Double, increment: Double) -> Double {
        guard increment > 0 else { return kg }
        let steps = (kg / increment + 0.5 + 1e-9).rounded(.down)
        return (steps * increment * 1000).rounded() / 1000
    }
}
