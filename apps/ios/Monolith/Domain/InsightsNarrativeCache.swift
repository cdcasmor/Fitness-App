import Foundation

/// Weekly insights AI summary cache (owner, 22 Dec): opening the page reuses the last summary until the
/// week's data changes (a new workout, PR, hard sets or a newly logged food day) or the user taps Refresh.
enum InsightsNarrativeCache {
    private static let storageKey = "insights.narrative.v1"

    private struct Entry: Codable {
        let key: String
        let narrative: AiInsightsClient.Narrative
    }

    /// What the summary depends on; a change here means the cached text is out of date.
    static func key(_ s: WeeklyInsightsMetrics.Snapshot) -> String {
        "\(s.weekLabel)|\(s.inProgress)|\(s.sessionsCompleted)/\(s.sessionsPlanned)|\(s.hardSets)|\(s.prs.count)|\(s.nutritionLoggedDays)"
    }

    static func load(for snapshot: WeeklyInsightsMetrics.Snapshot, defaults: UserDefaults = .standard) -> AiInsightsClient.Narrative? {
        guard let data = defaults.data(forKey: storageKey),
              let entry = try? JSONDecoder().decode(Entry.self, from: data),
              entry.key == key(snapshot) else { return nil }
        return entry.narrative
    }

    static func save(_ narrative: AiInsightsClient.Narrative, for snapshot: WeeklyInsightsMetrics.Snapshot,
                     defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(Entry(key: key(snapshot), narrative: narrative)) {
            defaults.set(data, forKey: storageKey)
        }
    }
}
