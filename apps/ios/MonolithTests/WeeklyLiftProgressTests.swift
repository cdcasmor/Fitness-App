import Foundation
import Testing
@testable import Monolith

@Suite("Weekly hard sets and lift changes (22 Dec)")
struct WeeklyLiftProgressTests {
    private let now = Date(timeIntervalSince1970: 1_765_650_000)

    private func session(daysAgo: Double, _ sets: [LoggedSet]) -> HistoryMetrics.SessionRecord {
        let end = now.addingTimeInterval(-daysAgo * 86_400)
        return .init(label: "A", startedAt: end.addingTimeInterval(-3600), endedAt: end, sets: sets)
    }

    @Test func hardSetsCountRpe7AndUpAndUnratedSets() {
        let sets = [
            LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 60, reps: 10, rpe: 6),
            LoggedSet(exerciseId: "bench_bb", setIndex: 1, loadKg: 80, reps: 5, rpe: 7),
            LoggedSet(exerciseId: "bench_bb", setIndex: 2, loadKg: 80, reps: 5, rpe: 9),
            LoggedSet(exerciseId: "bench_bb", setIndex: 3, loadKg: 80, reps: 5, rpe: 0),
            LoggedSet(exerciseId: "bench_bb", setIndex: 4, loadKg: 80, reps: 0, rpe: 9),
        ]
        #expect(WeeklyLiftProgress.hardSets(sets) == 3)
    }

    @Test func changeIsAgainstTheMostRecentEarlierSession() {
        let current = [session(daysAgo: 1, [LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 90, reps: 5, rpe: 8)])]
        let earlier = [
            session(daysAgo: 20, [LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 100, reps: 5, rpe: 8)]),
            session(daysAgo: 9, [LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 85, reps: 5, rpe: 8)]),
        ]
        let change = WeeklyLiftProgress.changes(current: current, earlier: earlier).first
        // 90×5 → 105 e1RM; 85×5 → 99 (rounded to 0.5) → +6
        #expect(change?.changeKg == 6)
    }

    @Test func firstTimeLiftHasNoChangeAndIsNotCompared() {
        let current = [session(daysAgo: 1, [
            LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 90, reps: 5, rpe: 8),
            LoggedSet(exerciseId: "squat_bb", setIndex: 0, loadKg: 120, reps: 5, rpe: 8),
        ])]
        let earlier = [session(daysAgo: 8, [LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 85, reps: 5, rpe: 8)])]
        let changes = WeeklyLiftProgress.changes(current: current, earlier: earlier)
        #expect(changes.first { $0.exerciseId == "squat_bb" }?.changeKg == nil)
        let counts = WeeklyLiftProgress.improved(changes)
        #expect(counts.improved == 1 && counts.compared == 1)
    }

    @Test func changeLabels() {
        #expect(WeeklyInsightsView.changeText(nil) == "FIRST TIME")
        #expect(WeeklyInsightsView.changeText(0.2) == "SAME")
        #expect(WeeklyInsightsView.changeText(7.5) == "↑ 7.5")
        #expect(WeeklyInsightsView.changeText(-5) == "↓ 5")
    }
}
