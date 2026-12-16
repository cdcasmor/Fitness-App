import Foundation

/// Weekly fuel view + water (Cesar, 16 Dec): calories per day Mon–Sun, consumed vs target so far,
/// ahead/behind pace, and a daily water goal. Pure.
enum NutritionWeek {
    struct Summary: Equatable {
        let perDay: [Int]          // Mon…Sun kcal
        let consumed: Int
        let targetToDate: Int      // target × days elapsed (today included)
        let weekTarget: Int
        var pace: Int { consumed - targetToDate } // + ahead (over), − behind (under)
        var paceText: String {
            guard targetToDate > 0 else { return "Set a calorie target to see your pace." }
            let pct = Double(abs(pace)) / Double(targetToDate)
            if pct <= 0.05 { return "On pace this week" }
            return pace > 0 ? "\(pace) kcal ahead of target so far" : "\(-pace) kcal behind target so far"
        }
    }

    static func summary(entries: [(Date, Int)], dailyTarget: Int, now: Date = .now, calendar: Calendar) -> Summary {
        var cal = calendar
        cal.firstWeekday = 2
        guard let week = cal.dateInterval(of: .weekOfYear, for: now) else {
            return Summary(perDay: Array(repeating: 0, count: 7), consumed: 0, targetToDate: 0, weekTarget: 0)
        }
        var perDay = Array(repeating: 0, count: 7)
        for (date, kcal) in entries where week.contains(date) {
            let idx = (cal.component(.weekday, from: date) + 5) % 7
            perDay[idx] += kcal
        }
        let elapsed = ((cal.component(.weekday, from: now) + 5) % 7) + 1
        return Summary(perDay: perDay, consumed: perDay.reduce(0, +), targetToDate: dailyTarget * elapsed,
                       weekTarget: dailyTarget * 7)
    }

    /// ~35 ml per kg bodyweight, 2–4 L bounds; 2.5 L when weight is unknown.
    static func waterGoalMl(weightKg: Double) -> Int {
        guard weightKg > 0 else { return 2500 }
        let raw = weightKg * 35
        return Int((min(4000, max(2000, raw)) / 250).rounded()) * 250
    }
}
