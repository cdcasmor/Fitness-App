import Foundation
import Testing
@testable import Monolith

@Suite("Weekly insights summary cache")
struct InsightsNarrativeCacheTests {
    private func snapshot(sessions: Int = 3, hardSets: Int = 30) -> WeeklyInsightsMetrics.Snapshot {
        WeeklyInsightsMetrics.Snapshot(
            weekLabel: "Week 1 of 6", sessionsCompleted: sessions, sessionsPlanned: 6, adherencePct: 50,
            totalVolumeKg: 0, priorVolumeKg: 0, volumeDeltaPct: nil, averageRpe: nil,
            nutritionOnTargetDays: 0, nutritionLoggedDays: 2, nutritionConsistencyPct: 0,
            avgKcal: 0, kcalTarget: 0, avgProteinG: 0, proteinTargetG: 0, prs: [], hardSets: hardSets)
    }

    private func freshDefaults() -> UserDefaults {
        let name = "insights-cache-test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func reusesTheSummaryWhileTheWeekIsUnchanged() {
        let d = freshDefaults()
        let n = AiInsightsClient.Narrative(headline: "Good week", summary: "s", highlights: [], focusNextWeek: "f")
        InsightsNarrativeCache.save(n, for: snapshot(), defaults: d)
        #expect(InsightsNarrativeCache.load(for: snapshot(), defaults: d) == n)
    }

    @Test func aNewWorkoutOrMoreHardSetsMeansAFreshSummary() {
        let d = freshDefaults()
        let n = AiInsightsClient.Narrative(headline: "Good week", summary: "s", highlights: [], focusNextWeek: "f")
        InsightsNarrativeCache.save(n, for: snapshot(), defaults: d)
        #expect(InsightsNarrativeCache.load(for: snapshot(sessions: 4), defaults: d) == nil)
        #expect(InsightsNarrativeCache.load(for: snapshot(hardSets: 40), defaults: d) == nil)
    }
}
