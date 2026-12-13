import Foundation
import Testing
@testable import Monolith

@Suite("I1 Weekly Insights Metrics & Client")
struct WeeklyInsightsTests {
    @Test func computesDeterministicWeeklyAdherenceVolumeDeltaAndPrs() {
        let now = Date(timeIntervalSince1970: 1_765_650_000)
        let currentSession = HistoryMetrics.SessionRecord(
            label: "UPPER A",
            startedAt: now.addingTimeInterval(-2 * 86_400),
            endedAt: now.addingTimeInterval(-2 * 86_400 + 3600),
            sets: [
                LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 100, reps: 5, rpe: 8.5),
                LoggedSet(exerciseId: "bench_bb", setIndex: 1, loadKg: 100, reps: 5, rpe: 8.5)
            ]
        )
        let priorSession = HistoryMetrics.SessionRecord(
            label: "UPPER A",
            startedAt: now.addingTimeInterval(-10 * 86_400),
            endedAt: now.addingTimeInterval(-10 * 86_400 + 3600),
            sets: [LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 5, rpe: 8.0)]
        )
        let foods = [
            WeeklyInsightsMetrics.FoodSample(loggedAt: now.addingTimeInterval(-3600), kcal: 2480, proteinG: 185),
            WeeklyInsightsMetrics.FoodSample(loggedAt: now.addingTimeInterval(-86_400), kcal: 2520, proteinG: 175)
        ]

        let snapshot = WeeklyInsightsMetrics.compute(
            weekLabel: "Week 3 of 6",
            daysPerWeek: 4,
            kcalTarget: 2500,
            proteinTargetG: 180,
            timeZone: TimeZone(secondsFromGMT: 0)!,
            sessions: [currentSession, priorSession],
            foods: foods,
            now: now
        )

        #expect(snapshot.sessionsCompleted == 1)
        #expect(snapshot.adherencePct == 25)
        #expect(snapshot.totalVolumeKg == 1000)
        #expect(snapshot.priorVolumeKg == 400)
        #expect(snapshot.volumeDeltaPct == 150.0)
        #expect(snapshot.averageRpe == 8.5)
        #expect(snapshot.nutritionOnTargetDays == 2)
        #expect(snapshot.prs.first?.exerciseId == "bench_bb")
    }

    @Test func insightsClientRequiresSignedInToken() async {
        let snap = WeeklyInsightsMetrics.compute(
            weekLabel: "Week 1 of 6", daysPerWeek: 4, kcalTarget: 2500, proteinTargetG: 180,
            timeZone: .gmt, sessions: [], foods: []
        )
        let client = AiInsightsClient(tokenProvider: { nil })
        do {
            _ = try await client.fetchInsights(snapshot: snap)
            Issue.record("Expected AiAuthError.signedOut")
        } catch let err as AiAuthError {
            #expect(err == .signedOut)
            #expect(err.localizedDescription == "Sign in to use AI features")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
