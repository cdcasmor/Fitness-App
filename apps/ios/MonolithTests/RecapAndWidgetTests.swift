import DesignSystem
import Foundation
import Testing
@testable import Monolith

@Suite("Monthly recap and widget snapshot")
struct RecapAndWidgetTests {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    private func date(_ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: m, day: d, hour: 12))! }
    private func rec(_ d: Date, _ sets: Int) -> HistoryMetrics.SessionRecord {
        .init(label: "A", startedAt: d, endedAt: d,
              sets: (0..<sets).map { LoggedSet(exerciseId: "bench", setIndex: $0, loadKg: 100, reps: 10, rpe: 8) })
    }

    @Test func recapCountsOnlyThatMonth() {
        let records = [rec(date(11, 2), 10), rec(date(11, 20), 12), rec(date(12, 1), 8)]
        let r = MonthlyRecap.recap(for: date(11, 15), records: records, prDates: [date(11, 20), date(12, 1)],
                                   weights: [(date(11, 1), 80.0), (date(11, 30), 78.6)],
                                   proteinHitDays: [date(11, 3), date(11, 3), date(12, 2)], calendar: cal)
        #expect(r?.workouts == 2 && r?.sets == 22 && r?.prs == 1)
        #expect(r?.volumeKg == 22_000 && r?.weightChangeKg == -1.4 && r?.proteinDays == 1)
        // One row of four on the card: Workouts · Hard sets · PRs · Time (sessions here have zero length).
        #expect(r?.headline.map(\.0) == ["Workouts", "Hard sets", "PRs", "Time"])
        #expect(r?.hardSets == 22 && r?.timeText == "0 min")
        #expect(MonthlyRecap.recap(for: date(10, 1), records: records, prDates: [], weights: [], proteinHitDays: [], calendar: cal) == nil)
    }

    @Test func recapShowsLastMonthEarlyInTheMonth() {
        #expect(cal.component(.month, from: MonthlyRecap.monthToShow(now: date(12, 3), calendar: cal)) == 11)
        #expect(cal.component(.month, from: MonthlyRecap.monthToShow(now: date(12, 18), calendar: cal)) == 12)
    }

    @Test func widgetEatenResetsOnANewDay() {
        let s = DailyWidgetSnapshot(day: date(12, 18), kcalEaten: 900, kcalTarget: 2400, proteinEatenG: 60, proteinTargetG: 160, streakWeeks: 2)
        #expect(s.eaten(on: date(12, 18), calendar: cal) == (900, 60))
        #expect(s.eaten(on: date(12, 19), calendar: cal) == (0, 0))
    }
}
