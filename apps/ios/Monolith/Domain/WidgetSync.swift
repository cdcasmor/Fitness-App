import DesignSystem
import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

/// Saves what the Fuel and Streak widgets show, and reloads them (18 Dec).
@MainActor
enum WidgetSync {
    /// `logDates` nil keeps the streak saved last time (Fuel tab doesn't load workouts).
    static func daily(profile: Profile, food: [FoodEntry], logDates: [Date]?, now: Date = .now) {
        let cal = NutritionDays.calendar(profile.timeZone)
        let today = food.filter { $0.waterMl == 0 && cal.isDate($0.loggedAt, inSameDayAs: now) }
        let snapshot = DailyWidgetSnapshot(
            day: now,
            kcalEaten: today.reduce(0) { $0 + $1.kcal }, kcalTarget: profile.kcalTarget,
            proteinEatenG: Int(today.reduce(0) { $0 + $1.proteinG }.rounded()), proteinTargetG: profile.proteinTargetG,
            streakWeeks: logDates.map { TodayRings.weekStreak(sessionDates: $0, daysPerWeek: profile.daysPerWeek, now: now) }
                ?? DailyWidgetStore.load()?.streakWeeks ?? 0)
        guard snapshot != DailyWidgetStore.load() else { return }
        DailyWidgetStore.save(snapshot)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: "FuelWidget")
        WidgetCenter.shared.reloadTimelines(ofKind: "StreakWidget")
        #endif
    }
}
