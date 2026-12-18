import Foundation

/// Adaptive calories (approved 18 Dec): works out your real daily burn from your weight trend and the food you
/// logged, then suggests a target that hits your planned pace. Only suggests; applying counts as a body-goal
/// change (D-63). 7,700 kcal ≈ 1 kg of body weight. Pure.
enum AdaptiveCalories {
    static let windowDays = 21
    static let minSpanDays = 14
    static let minWeighIns = 10
    static let minLoggedDays = 10
    static let kcalPerKg = 7700.0
    static let minChange = 100
    static let maxStep = 300
    static let floorKcal = 1200

    struct Suggestion: Equatable, Sendable {
        let estimatedBurn: Int
        let currentTarget: Int
        let suggestedTarget: Int
        let actualPctPerWeek: Double
        let plannedPctPerWeek: Double
        var delta: Int { suggestedTarget - currentTarget }
    }

    /// `weights`: weigh-ins; `intake`: total kcal for each day with food logged (days with nothing are skipped,
    /// not treated as zero). Returns nil until there's enough data or when the current target is already right.
    static func suggest(weights: [(Date, Double)], intake: [(Date, Int)], currentTarget: Int,
                        ratePctBw: Double, now: Date = .now) -> Suggestion? {
        let from = now.addingTimeInterval(-Double(windowDays) * 86_400)
        let w = weights.filter { $0.0 >= from && $0.0 <= now }.sorted { $0.0 < $1.0 }
        let food = intake.filter { $0.0 >= from && $0.0 <= now && $0.1 > 0 }
        guard w.count >= minWeighIns, food.count >= minLoggedDays, currentTarget > 0,
              let first = w.first, let last = w.last,
              last.0.timeIntervalSince(first.0) >= Double(minSpanDays) * 86_400,
              let slopePerDay = slope(w) else { return nil }
        let avgIntake = Double(food.reduce(0) { $0 + $1.1 }) / Double(food.count)
        let burn = avgIntake - slopePerDay * kcalPerKg
        let weight = w.map(\.1).reduce(0, +) / Double(w.count)
        let plannedPerDayKg = weight * ratePctBw / 100 / 7
        let ideal = Int((burn + plannedPerDayKg * kcalPerKg).rounded())
        let step = max(-maxStep, min(maxStep, ideal - currentTarget))
        guard abs(step) >= minChange else { return nil }
        let suggested = max(floorKcal, Int((Double(currentTarget + step) / 10).rounded()) * 10)
        guard suggested != currentTarget else { return nil }
        return Suggestion(estimatedBurn: Int((burn / 10).rounded()) * 10, currentTarget: currentTarget,
                          suggestedTarget: suggested, actualPctPerWeek: slopePerDay * 7 / weight * 100,
                          plannedPctPerWeek: ratePctBw)
    }

    /// Least-squares slope in kg per day.
    static func slope(_ points: [(Date, Double)]) -> Double? {
        guard points.count >= 2, let t0 = points.first?.0 else { return nil }
        let xs = points.map { $0.0.timeIntervalSince(t0) / 86_400 }, ys = points.map(\.1)
        let mx = xs.reduce(0, +) / Double(xs.count), my = ys.reduce(0, +) / Double(ys.count)
        let den = zip(xs, xs).reduce(0) { $0 + ($1.0 - mx) * ($1.1 - mx) }
        guard den > 0 else { return nil }
        return zip(xs, ys).reduce(0) { $0 + ($1.0 - mx) * ($1.1 - my) } / den
    }

    /// New macros for a new calorie target: protein and fat stay, carbs take the difference (4 kcal/g).
    static func macros(for target: Int, current: Int, carbsG: Int) -> Int {
        max(0, carbsG + (target - current) / 4)
    }
}
