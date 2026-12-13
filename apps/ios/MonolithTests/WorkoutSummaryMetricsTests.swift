import Foundation
import Testing
@testable import Monolith

struct WorkoutSummaryMetricsTests {
    @Test func computesDurationTonnageSetsAndAverageRpe() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let end = start.addingTimeInterval(45 * 60 + 12)
        let sets = [
            LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 100, reps: 5, rpe: 8.0),
            LoggedSet(exerciseId: "bench_bb", setIndex: 1, loadKg: 100, reps: 5, rpe: 9.0),
            LoggedSet(exerciseId: "row_bb", setIndex: 0, loadKg: 80, reps: 10, rpe: 8.5),
        ]
        let stats = WorkoutSummaryMetrics.compute(startedAt: start, endedAt: end, sets: sets)
        #expect(stats.durationText == "45:12")
        #expect(stats.tonnageText == "1,800")
        #expect(stats.setsText == "3")
        #expect(stats.avgRpeText == "8.5")
    }

    @Test func handlesEmptySetsAndHourLongSessions() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let end = start.addingTimeInterval(3665)
        let stats = WorkoutSummaryMetrics.compute(startedAt: start, endedAt: end, sets: [])
        #expect(stats.durationText == "1:01:05")
        #expect(stats.tonnageText == "0")
        #expect(stats.setsText == "0")
        #expect(stats.avgRpeText == "—")
    }
}
