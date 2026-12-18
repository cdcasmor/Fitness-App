import Foundation
import Testing
@testable import Monolith

@Suite("Today rings")
struct TodayRingsTests {
    @Test func ringsCloseAndShowNoDataHonestly() {
        let r = TodayRings.rings(trainedToday: false, sessionsThisWeek: 4, daysPerWeek: 4, proteinG: 150, proteinTargetG: 160,
                                 steps: nil, stepsGoal: 8000, sleepMinutes: 390)
        #expect(r[0].closed && r[0].detail == "Rest day")          // week done → rest day counts
        #expect(r[1].closed)                                       // 150 ≥ 90 % of 160
        #expect(r[2].progress == nil && r[2].detail == "No data")  // no Health data: no fake zero
        #expect(!r[3].closed && r[3].detail == "6.5 h")
    }

    @Test func trainRingOpenMidWeekWithoutASession() {
        let r = TodayRings.rings(trainedToday: false, sessionsThisWeek: 1, daysPerWeek: 4, proteinG: 0, proteinTargetG: 0,
                                 steps: 4000, stepsGoal: 8000, sleepMinutes: nil)
        #expect(r[0].progress == 0 && r[0].detail == "1/4 this week")
        #expect(r[1].progress == nil)
        #expect(r[2].progress == 0.5)
    }

    @Test func weekStreakCountsFullWeeksAndTodaysWeekOnceHit() {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 12))! // a Friday
        func days(weeksAgo: Int, count: Int) -> [Date] {
            (0..<count).map { cal.date(byAdding: .day, value: -7 * weeksAgo - $0, to: now)! }
        }
        let dates = days(weeksAgo: 1, count: 3) + days(weeksAgo: 2, count: 3) + days(weeksAgo: 3, count: 1)
        #expect(TodayRings.weekStreak(sessionDates: dates, daysPerWeek: 3, now: now, calendar: cal) == 2)
        #expect(TodayRings.weekStreak(sessionDates: dates + days(weeksAgo: 0, count: 3), daysPerWeek: 3, now: now, calendar: cal) == 3)
    }
}
