import Foundation

/// Daily nutrition totals, heatmap intensity tiers, streaks, and 4-macro bar data
/// in the user's own time zone (D-31 time-zone decision, docs/04 nutrition_daily, F-12).
enum NutritionDays {
    enum CellIntensity: Equatable, Sendable {
        case none
        case partial
        case onTarget
    }

    struct MacroBar: Identifiable, Equatable, Sendable {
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

    static func calendar(_ tz: TimeZone) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = tz
        return c
    }

    static func kcal(on day: Date, entries: [(Date, Int)], tz: TimeZone) -> Int {
        let cal = calendar(tz)
        return entries.filter { cal.isDate($0.0, inSameDayAs: day) }.reduce(0) { $0 + $1.1 }
    }

    /// Green/lime when within ±10% of target (F-12).
    static func withinTarget(_ kcal: Int, target: Int) -> Bool {
        guard target > 0, kcal > 0 else { return false }
        return abs(Double(kcal - target)) <= 0.1 * Double(target)
    }

    /// Maps a day's calorie total to a 3-tier Stitch heatmap intensity cell (N1).
    static func intensity(kcal: Int, target: Int) -> CellIntensity {
        guard kcal > 0 else { return .none }
        return withinTarget(kcal, target: target) ? .onTarget : .partial
    }

    /// Consecutive days ending today (or yesterday if today isn't logged yet) that met ±10% target
    /// (or had logged calories when no target is configured yet).
    static func currentStreak(
        entries: [(Date, Int)],
        target: Int,
        tz: TimeZone,
        now: Date = .now,
        windowDays: Int = 28
    ) -> Int {
        let cal = calendar(tz)
        let isQualifying: (Int) -> Bool = { dayKcal in
            target > 0 ? withinTarget(dayKcal, target: target) : dayKcal > 0
        }
        let todayKcal = kcal(on: now, entries: entries, tz: tz)
        let startOffset = isQualifying(todayKcal) ? 0 : 1
        var streak = 0
        for offset in startOffset..<windowDays {
            guard let day = cal.date(byAdding: .day, value: -offset, to: now) else { break }
            if isQualifying(kcal(on: day, entries: entries, tz: tz)) {
                streak += 1
            } else {
                break
            }
        }
        return streak
    }

    /// Builds the four Stitch `02. TODAY'S FUEL` bars (CALORIES / PROTEIN / CARBS / FAT).
    static func macroBars(
        kcal: Int,
        proteinG: Double,
        carbsG: Double,
        fatG: Double,
        kcalTarget: Int,
        proteinTargetG: Int,
        carbsTargetG: Int,
        fatTargetG: Int
    ) -> [MacroBar] {
        [
            MacroBar(id: "kcal", label: "CALORIES", current: kcal, target: kcalTarget, unit: "KCAL"),
            MacroBar(id: "protein", label: "PROTEIN", current: Int(proteinG.rounded()), target: proteinTargetG, unit: "G"),
            MacroBar(id: "carbs", label: "CARBS", current: Int(carbsG.rounded()), target: carbsTargetG, unit: "G"),
            MacroBar(id: "fat", label: "FAT", current: Int(fatG.rounded()), target: fatTargetG, unit: "G"),
        ]
    }
}
