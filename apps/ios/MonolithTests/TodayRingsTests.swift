import Foundation
import Testing
@testable import Monolith

@Suite("Today rings")
struct TodayRingsTests {
    @Test func ringsShowReadinessProteinStepsSleepAndNoDataHonestly() {
        let r = TodayRings.rings(
            readinessScore: 84,
            proteinG: 150, proteinTargetG: 160,
            steps: nil, stepsGoal: 8000,
            sleepMinutes: 390
        )
        #expect(r.map(\.kind) == [.readiness, .protein, .steps, .sleep])
        #expect(r[0].progress == 0.84 && r[0].detail == "84/100" && !r[0].closed)
        #expect(r[1].closed)                                       // 150 ≥ 90 % of 160
        #expect(r[2].progress == nil && r[2].detail == "No data")  // no Health data: no fake zero
        #expect(!r[3].closed && r[3].detail == "6.5 h")
    }

    @Test func readinessShowsNoDataWhenHealthDisconnected() {
        let r = TodayRings.rings(
            readinessScore: nil,
            proteinG: 0, proteinTargetG: 0,
            steps: 4000, stepsGoal: 8000,
            sleepMinutes: nil
        )
        #expect(r[0].progress == nil && r[0].detail == "No data")
        #expect(r[1].progress == nil)
        #expect(r[2].progress == 0.5)
    }

    @Test func weekStreakCountsFullWeeksAndTodaysWeekOnceHit() {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 12))!
        func days(weeksAgo: Int, count: Int) -> [Date] {
            (0..<count).map { cal.date(byAdding: .day, value: -7 * weeksAgo - $0, to: now)! }
        }
        let dates = days(weeksAgo: 1, count: 3) + days(weeksAgo: 2, count: 3) + days(weeksAgo: 3, count: 1)
        #expect(TodayRings.weekStreak(sessionDates: dates, daysPerWeek: 3, now: now, calendar: cal) == 2)
        #expect(TodayRings.weekStreak(sessionDates: dates + days(weeksAgo: 0, count: 3), daysPerWeek: 3, now: now, calendar: cal) == 3)
    }
}
