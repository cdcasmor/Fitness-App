import Foundation
import Testing
@testable import Monolith

struct NutritionHubTests {
    @Test func intensityCategorizesNonePartialAndOnTarget() {
        #expect(NutritionDays.intensity(kcal: 0, target: 2200) == .none)
        #expect(NutritionDays.intensity(kcal: 1500, target: 2200) == .partial)
        #expect(NutritionDays.intensity(kcal: 2100, target: 2200) == .onTarget)
        #expect(NutritionDays.intensity(kcal: 1800, target: 0) == .partial)
    }

    @Test func currentStreakCountsConsecutiveOnTargetDays() {
        let tz = TimeZone(identifier: "UTC")!
        let cal = NutritionDays.calendar(tz)
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 12))!
        let dayMinus1 = cal.date(byAdding: .day, value: -1, to: now)!
        let dayMinus2 = cal.date(byAdding: .day, value: -2, to: now)!
        let dayMinus4 = cal.date(byAdding: .day, value: -4, to: now)!

        let entries: [(Date, Int)] = [
            (now, 2100),
            (dayMinus1, 2000),
            (dayMinus2, 1950),
            (dayMinus4, 2050),
        ]
        #expect(NutritionDays.currentStreak(entries: entries, target: 2000, tz: tz, now: now) == 3)
    }

    @Test func currentStreakContinuesFromYesterdayWhenTodayNotLoggedYet() {
        let tz = TimeZone(identifier: "UTC")!
        let cal = NutritionDays.calendar(tz)
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 13, hour: 9))!
        let yesterday = cal.date(byAdding: .day, value: -1, to: now)!
        let twoDaysAgo = cal.date(byAdding: .day, value: -2, to: now)!

        let entries: [(Date, Int)] = [(yesterday, 2050), (twoDaysAgo, 1980)]
        #expect(NutritionDays.currentStreak(entries: entries, target: 2000, tz: tz, now: now) == 2)
    }

    @Test func macroBarsFormatAllFourFuelBars() {
        let bars = NutritionDays.macroBars(
            kcal: 1800,
            proteinG: 140,
            carbsG: 190,
            fatG: 50,
            kcalTarget: 2400,
            proteinTargetG: 180,
            carbsTargetG: 250,
            fatTargetG: 0
        )
        #expect(bars.count == 4)
        #expect(bars.map(\.label) == ["CALORIES", "PROTEIN", "CARBS", "FAT"])
        #expect(bars[0].readout == "1800 / 2400 KCAL")
        #expect(bars[0].progress == 0.75)
        #expect(bars[3].readout == "50 / — G")
        #expect(bars[3].progress == 1.0)
    }
}
