import Foundation
import Testing
@testable import Monolith

@Suite("C2 Session & Exercise History Metrics")
struct HistoryMetricsTests {
    @Test func durationFormatsMinutesAndHoursAndClampsMinimum() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        #expect(HistoryMetrics.durationMinutes(startedAt: start, endedAt: start.addingTimeInterval(20)) == 1)
        #expect(HistoryMetrics.formatDuration(minutes: 45) == "45 MIN")
        #expect(HistoryMetrics.formatDuration(minutes: 60) == "1H")
        #expect(HistoryMetrics.formatDuration(minutes: 75) == "1H 15M")
    }

    @Test func estimated1RMFollowsEpleyFormulaAndHandlesEdgeCases() {
        #expect(HistoryMetrics.estimated1RM(loadKg: 100, reps: 1) == 100)
        #expect(HistoryMetrics.estimated1RM(loadKg: 100, reps: 6) == 120)
        #expect(HistoryMetrics.estimated1RM(loadKg: 0, reps: 10) == 0)
        #expect(HistoryMetrics.estimated1RM(loadKg: 80, reps: 0) == 0)
    }

    @Test func sessionSummaryComputesVolumeDurationAndTopSets() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let end = start.addingTimeInterval(48 * 60)
        let sets = [
            LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 6, rpe: 8.0),
            LoggedSet(exerciseId: "bench_bb", setIndex: 1, loadKg: 85, reps: 5, rpe: 8.5),
            LoggedSet(exerciseId: "row_bb", setIndex: 0, loadKg: 70, reps: 8, rpe: 8.0),
            LoggedSet(exerciseId: "curl_db", setIndex: 0, loadKg: 14, reps: 12, rpe: 8.5),
        ]
        let record = HistoryMetrics.SessionRecord(label: "UPPER A", startedAt: start, endedAt: end, sets: sets)
        let summary = HistoryMetrics.summarize(record, topSetLimit: 2)

        #expect(summary.durationMinutes == 48)
        #expect(summary.durationLabel == "48 MIN")
        #expect(summary.totalSets == 4)
        #expect(summary.totalVolumeKg == 1633)
        #expect(summary.topSets.count == 2)
        #expect(summary.topSets[0].exerciseId == "bench_bb")
        #expect(summary.topSets[0].loadKg == 85)
        #expect(summary.topSets[1].exerciseId == "row_bb")
    }

    @Test func exerciseHistoryTracksChronologicalPRsAndIgnoresOtherExercises() {
        let day1 = Date(timeIntervalSince1970: 1_700_000_000)
        let day2 = day1.addingTimeInterval(7 * 86_400)
        let day3 = day2.addingTimeInterval(7 * 86_400)

        let records = [
            // Intentionally out of order to verify chronological sorting.
            HistoryMetrics.SessionRecord(label: "UPPER A", startedAt: day3, endedAt: day3, sets: [
                LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 90, reps: 5, rpe: 8.5)
            ]),
            HistoryMetrics.SessionRecord(label: "LOWER A", startedAt: day2, endedAt: day2, sets: [
                LoggedSet(exerciseId: "squat_bb", setIndex: 0, loadKg: 120, reps: 5, rpe: 8.0)
            ]),
            HistoryMetrics.SessionRecord(label: "UPPER A", startedAt: day1, endedAt: day1, sets: [
                LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 5, rpe: 8.0),
                LoggedSet(exerciseId: "bench_bb", setIndex: 1, loadKg: 80, reps: 6, rpe: 8.5),
            ]),
            HistoryMetrics.SessionRecord(label: "UPPER A", startedAt: day2, endedAt: day2, sets: [
                LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 5, rpe: 8.5)
            ]),
        ]

        let history = HistoryMetrics.exerciseHistory(for: "bench_bb", from: records)
        #expect(history.totalSessions == 3)
        #expect(history.totalSets == 4)
        #expect(history.bestLoadKg == 90)
        #expect(history.points.map(\.isPR) == [true, false, true])
        #expect(history.points[0].date == day1)
        #expect(history.points[2].date == day3)
    }
}
