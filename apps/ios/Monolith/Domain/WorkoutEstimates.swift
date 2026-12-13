import Foundation

/// Deterministic display estimates and editorial copy for Workout Details (F-06, W1–W3).
/// Duration and kcal are pure display estimates derived from sets × rest + active work time.
enum WorkoutEstimates {
    struct SlotSpec: Equatable, Sendable {
        let block: Int
        let sets: Int
        let rpeTarget: Double
        let equipment: Equipment?
    }

    struct Summary: Equatable, Sendable {
        let durationMinutes: Int
        let difficultyLabel: String
        let estKcal: Int
        let overview: String
        let objectives: [String]
        let equipment: [Equipment]
    }

    /// Seconds per set (active work + rest) by block:
    /// Block 1 heavy compound ~210s (45s work + 165s rest), Block 2 accessory ~135s, Block 3 finisher ~90s.
    static func secondsPerSet(block: Int) -> Int {
        switch block {
        case 1: 210
        case 2: 135
        default: 90
        }
    }

    /// Estimated minutes for a single block (rounded up, minimum 1 min when non-empty).
    static func blockDurationMinutes(for slots: [SlotSpec]) -> Int {
        guard !slots.isEmpty else { return 0 }
        let totalSeconds = slots.reduce(0) { $0 + max(1, $1.sets) * secondsPerSet(block: $1.block) }
        return max(1, Int((Double(totalSeconds) / 60.0).rounded()))
    }

    /// Full session summary including warm-up buffer (6 min), difficulty label, kcal estimate, copy, and equipment.
    static func summary(
        sessionLabel: String,
        goal: Goal,
        week: Int,
        slots: [SlotSpec]
    ) -> Summary {
        let workSeconds = slots.reduce(0) { $0 + max(1, $1.sets) * secondsPerSet(block: $1.block) }
        let warmupSeconds = slots.isEmpty ? 0 : 360
        let durationMin = max(10, Int((Double(workSeconds + warmupSeconds) / 60.0).rounded()))

        // ~6.2 kcal/min moderate-high resistance training baseline, scaled slightly lower on deload week.
        let kcalRate = week >= 6 ? 5.0 : 6.2
        let estKcal = Int(((Double(durationMin) * kcalRate) / 5.0).rounded() * 5.0)

        let avgRpe: Double = slots.isEmpty
            ? 8.5
            : slots.reduce(0.0) { $0 + $1.rpeTarget } / Double(slots.count)
        let difficultyLabel: String = week >= 6
            ? "DELOAD"
            : String(format: "RPE %.1f", avgRpe)

        let equipment = Array(Set(slots.compactMap(\.equipment))).sorted { $0.label < $1.label }

        return Summary(
            durationMinutes: durationMin,
            difficultyLabel: difficultyLabel,
            estKcal: estKcal,
            overview: overviewText(sessionLabel: sessionLabel, goal: goal, week: week),
            objectives: objectivesList(sessionLabel: sessionLabel, week: week),
            equipment: equipment
        )
    }

    /// Short uppercase goal chip for the hero overlay.
    static func goalTag(for goal: Goal) -> String {
        switch goal {
        case .strength: "STRENGTH"
        case .hypertrophy: "HYPERTROPHY"
        case .hybrid: "HYBRID"
        case .performance: "ATHLETIC"
        }
    }

    /// Two-letter badge fallback when an exercise thumbnail asset is not bundled yet.
    static func equipmentBadge(for equipment: Equipment?) -> String {
        switch equipment {
        case .barbell: "BB"
        case .dumbbell: "DB"
        case .machine: "MC"
        case .cable: "CB"
        case .bodyweight: "BW"
        case nil: "EX"
        }
    }

    private static func overviewText(sessionLabel: String, goal: Goal, week: Int) -> String {
        let focus = sessionLabel.uppercased().contains("LOWER")
            ? "lower-body force production, posterior chain stability, and unilateral control"
            : "upper-body pressing strength, horizontal/vertical pulling balance, and hypertrophy volume"
        if week >= 6 {
            return "Week 6 deload session targeting \(focus). Loads drop 15% with identical sets to clear fatigue before the next mesocycle."
        }
        return "Structured 3-block \(goal.label.lowercased()) session targeting \(focus). Every working load adapts automatically via NSOD RPE targets."
    }

    private static func objectivesList(sessionLabel: String, week: Int) -> [String] {
        let primary = sessionLabel.uppercased().contains("LOWER")
            ? "Drive crisp bar speed on primary lower-body compounds without lumbar breakdown."
            : "Execute heavy compound presses and pulls with full range of motion and controlled eccentrics."
        let second = week >= 6
            ? "Keep every set crisp at RPE 6–7 to prioritize systemic recovery."
            : "Hit top-of-range reps cleanly at target RPE to trigger the next NSOD load progression."
        let third = "Maintain strict rest intervals across accessory and finisher blocks to preserve quality volume."
        return [primary, second, third]
    }
}
