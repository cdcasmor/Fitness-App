import Foundation

/// Pure display metrics for Command Center (F-05): readiness state (M5 placeholder until HealthKit),
/// weekly day-letter cadence segments, and live metabolic adherence from on-device nutrition logs.
enum CommandCenterMetrics {
    struct ReadinessState: Equatable, Sendable {
        let isConnected: Bool
        let scorePercent: Int?
        let strain: String
        let sleepArc: String
        let hrv: String

        var dialFraction: Double {
            guard isConnected, let scorePercent else { return 0 }
            return min(max(Double(scorePercent) / 100.0, 0), 1)
        }

        var dialLabel: String {
            guard isConnected, let scorePercent else { return "--%" }
            return "\(min(max(scorePercent, 0), 100))%"
        }

        var statusBadge: String {
            isConnected ? "Health connected" : "Connect Apple Health"
        }

        static let disconnected = ReadinessState(
            isConnected: false,
            scorePercent: nil,
            strain: "--",
            sleepArc: "--",
            hrv: "--"
        )
    }

    struct DaySegment: Identifiable, Equatable, Sendable {
        let id: Int
        let letter: String
        let isCompleted: Bool
        let isToday: Bool
        let isTargetSlot: Bool
    }

    struct MetabolicSummary: Equatable, Sendable {
        let bars: [NutritionDays.MacroBar]
        let adherencePercent: Int?
        let hasTargets: Bool
        let hasEntries: Bool
    }

    /// Seven Monday-first day segments (`M T W T F S S`) reflecting sessions completed this week.
    /// `trainedDays`: Monday-first indices of days with a logged session this week (the real days,
    /// not the first N slots, so Tuesday's workout lights Tuesday).
    static func weekSegments(
        trainedDays: Set<Int>,
        daysPerWeek: Int,
        todayWeekday: Int
    ) -> [DaySegment] {
        let letters = ["M", "T", "W", "T", "F", "S", "S"]
        // Convert Apple Calendar weekday (1=Sun..7=Sat) to Monday-first index (0=Mon..6=Sun).
        let todayIndex = (todayWeekday + 5) % 7
        let clampedTarget = max(1, min(daysPerWeek, 7))
        return letters.enumerated().map { index, letter in
            DaySegment(
                id: index,
                letter: letter,
                isCompleted: trainedDays.contains(index),
                isToday: index == todayIndex,
                isTargetSlot: index < clampedTarget
            )
        }
    }

    /// Builds the dashboard's fuel bars from today's `FoodEntry` totals and profile targets.
    /// Uses NutritionDays.macroBars so the dashboard and the Nutrition tab can never disagree.
    static func metabolicSummary(
        kcal: Int,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        kcalTarget: Int,
        proteinTargetG: Int,
        carbsTargetG: Int,
        fatTargetG: Int
    ) -> MetabolicSummary {
        let hasEntries = kcal > 0 || proteinG > 0 || carbsG > 0 || fatG > 0
        let bars = NutritionDays.macroBars(
            kcal: kcal, proteinG: proteinG, carbsG: carbsG, fatG: fatG,
            kcalTarget: kcalTarget, proteinTargetG: proteinTargetG,
            carbsTargetG: carbsTargetG, fatTargetG: fatTargetG
        )
        let withTargets = bars.filter { $0.target > 0 }
        let hasTargets = !withTargets.isEmpty
        // Average progress toward each set target (capped at 100%), as before; now all four macros.
        let ratios = withTargets.map { min(Double($0.current) / Double($0.target), 1.0) }
        let adherencePercent: Int? = ratios.isEmpty
            ? nil
            : Int(((ratios.reduce(0, +) / Double(ratios.count)) * 100).rounded())
        return MetabolicSummary(bars: bars, adherencePercent: adherencePercent, hasTargets: hasTargets, hasEntries: hasEntries)
    }

    /// Short uppercase tag for the hero photo overlay (`STRENGTH`, `HYPERTROPHY`, `HYBRID`, `ATHLETIC`).
    static func shortGoalTag(for goal: Goal) -> String {
        switch goal {
        case .strength: "STRENGTH"
        case .hypertrophy: "HYPERTROPHY"
        case .hybrid: "HYBRID"
        case .performance: "ATHLETIC"
        }
    }

    /// Formatted phase badge derived from the current mesocycle week (`PHASE 01`, `DELOAD`).
    static func phaseTag(week: Int) -> String {
        week >= 6 ? "DELOAD" : "PHASE 01"
    }
}
