import Foundation
import Testing
@testable import Monolith

@Suite("Strength progress, milestones, goal date")
struct ProgressInsightsTests {
    private static let catalog: [String: (name: String, pattern: Pattern)] = [
        "bench": ("Bench press", Pattern.horizontalPush), "incline": ("Incline press", Pattern.horizontalPush),
        "squat": ("Back squat", Pattern.squat),
    ]
    private let lookup: StrengthProgress.Lookup = { id in ProgressInsightsTests.catalog[id] }
    private func day(_ n: Int) -> Date { Date(timeIntervalSince1970: 1_800_000_000 + Double(n) * 86_400) }
    private func session(_ n: Int, _ sets: [(String, Double, Int)]) -> HistoryMetrics.SessionRecord {
        .init(label: "S\(n)", startedAt: day(n), endedAt: day(n),
              sets: sets.enumerated().map { LoggedSet(exerciseId: $1.0, setIndex: $0, loadKg: $1.1, reps: $1.2, rpe: 8) })
    }

    @Test func picksTheMostLoggedExercisePerPatternAndMeasuresChange() {
        let records = [session(0, [("bench", 80, 5), ("squat", 100, 5)]),
                       session(3, [("bench", 85, 5), ("incline", 60, 8)]),
                       session(7, [("bench", 90, 5)])]
        let lifts = StrengthProgress.lifts(records: records, lookup: lookup)
        #expect(lifts.map(\.name) == ["Bench press"]) // squat logged once, incline once
        #expect(lifts[0].change > 9)
    }

    @Test func firstSessionIsABaselineNotAPR() {
        let records = [session(0, [("bench", 80, 5)]), session(3, [("bench", 85, 5)]), session(7, [("bench", 82, 5)])]
        let prs = StrengthProgress.recentPRs(records: records, lookup: lookup)
        #expect(prs.count == 1 && prs[0].loadKg == 85)
    }

    @Test func milestonesReachedAndNext() {
        let records = [session(0, [("bench", 95, 3)]), session(3, [("bench", 100, 2)])]
        let all = Milestones.all(workoutDates: (0..<12).map(day), records: records, lookup: lookup,
                                 weekStreak: 2, proteinStreakDays: 3, now: day(20))
        let ten = all.first { $0.id == "workouts-10" }
        #expect(ten?.achievedAt == day(9))
        #expect(all.first { $0.id == "lift-bench-100" }?.achievedAt == day(3))
        let (recent, next) = Milestones.recentAndNext(all)
        #expect(recent.first?.id == "workouts-10")
        #expect(next?.id == "streak-4") // 2 of 4 weeks; 140 kg stays hidden until within 75 %
    }

    @Test func proteinStreakCountsBackFromYesterdayIfTodayIsShort() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let today = cal.startOfDay(for: day(10))
        var map: [Date: Double] = [today: 50]
        for i in 1...4 { map[cal.date(byAdding: .day, value: -i, to: today)!] = 150 }
        #expect(Milestones.proteinStreak(dailyProtein: map, target: 160, today: today, calendar: cal) == 4)
    }

    @Test func goalDateOnlyWhenHeadingThere() {
        #expect(BodyTrend.goalDate(weeksToTarget: nil) == nil)
        #expect(BodyTrend.goalDate(weeksToTarget: 300) == nil)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        #expect(BodyTrend.goalDate(weeksToTarget: 2, now: day(0), calendar: utc) == day(14))
    }
}
