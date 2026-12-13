import Foundation

/// Daily nutrition totals in the user's own time zone (D-31 time-zone decision, docs/04 nutrition_daily).
enum NutritionDays {
    static func calendar(_ tz: TimeZone) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = tz
        return c
    }

    static func kcal(on day: Date, entries: [(Date, Int)], tz: TimeZone) -> Int {
        let cal = calendar(tz)
        return entries.filter { cal.isDate($0.0, inSameDayAs: day) }.reduce(0) { $0 + $1.1 }
    }

    /// Green when within ±10% of target (F-12).
    static func withinTarget(_ kcal: Int, target: Int) -> Bool {
        guard target > 0, kcal > 0 else { return false }
        return abs(Double(kcal - target)) <= 0.1 * Double(target)
    }
}
