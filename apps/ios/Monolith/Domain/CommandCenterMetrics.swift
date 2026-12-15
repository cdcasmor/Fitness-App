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

    struct MacroBarData: Identifiable, Equatable, Sendable {
        let id: String
        let label: String
        let current: Int
        let target: Int
        let unit: String

        var progress: Double {
            guard target > 0 else { return current > 0 ? 1 : 0 }
            return min(max(Double(current) / Double(target), 0), 1)
        }

        var readout: String {
            let targetText = target > 0 ? "\(target)" : "—"
            return "\(current) / \(targetText) \(unit)"
        }
    }

    struct MetabolicSummary: Equatable, Sendable {
        let bars: [MacroBarData]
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

    /// Builds live metabolic adherence bars from today's `FoodEntry` totals and profile targets.
    static func metabolicSummary(
        kcal: Int,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        kcalTarget: Int,
        proteinTargetG: Int
    ) -> MetabolicSummary {
        let hasEntries = kcal > 0 || proteinG > 0 || carbsG > 0 || fatG > 0
        let hasTargets = kcalTarget > 0 || proteinTargetG > 0
        let bars: [MacroBarData] = [
            MacroBarData(id: "kcal", label: "CALORIES", current: kcal, target: kcalTarget, unit: "KCAL"),
            MacroBarData(id: "protein", label: "PROTEIN", current: Int(proteinG.rounded()), target: proteinTargetG, unit: "G"),
            MacroBarData(id: "carbs", label: "CARBS", current: Int(carbsG.rounded()), target: 0, unit: "G"),
            MacroBarData(id: "fat", label: "FAT", current: Int(fatG.rounded()), target: 0, unit: "G"),
        ]
        var ratios: [Double] = []
        if kcalTarget > 0 { ratios.append(min(Double(kcal) / Double(kcalTarget), 1.0)) }
        if proteinTargetG > 0 { ratios.append(min(proteinG / Double(proteinTargetG), 1.0)) }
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
