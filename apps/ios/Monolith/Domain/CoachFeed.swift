import Foundation

/// The single Coach slot on Today (D-64): everything that wants your attention, most important first.
/// "Not now" hides an item for 7 days; patterns for 30; milestones once seen. Pure apart from storage.
enum CoachFeed {
    enum Item: Identifiable, Equatable, Sendable {
        case rule
        case calories(AdaptiveCalories.Suggestion)
        case plateau(Plateau.Stall)
        case milestone(Milestones.Milestone)
        case pattern(PersonalPatterns.Insight)

        var id: String {
            switch self {
            case .rule: "rule"
            case .calories: "calories"
            case .plateau(let s): "plateau-\(s.exerciseId)"
            case .milestone(let m): "milestone-\(m.id)"
            case .pattern(let p): "pattern-\(p.id)"
            }
        }
    }

    static func items(rule: Bool, calories: AdaptiveCalories.Suggestion?, stalls: [Plateau.Stall],
                      milestones: [Milestones.Milestone], patterns: [PersonalPatterns.Insight],
                      hidden: (String) -> Bool, now: Date = .now) -> [Item] {
        var out: [Item] = []
        if rule { out.append(.rule) } // already snoozable through CoachingState
        if let calories { out.append(.calories(calories)) }
        out += stalls.prefix(2).map { .plateau($0) }
        out += milestones.filter { !$0.ongoing && ($0.achievedAt.map { now.timeIntervalSince($0) < 3 * 86_400 } ?? false) }
            .map { .milestone($0) }
        out += patterns.prefix(1).map { .pattern($0) }
        return out.filter { $0 == .rule || !hidden($0.id) }
    }

    // MARK: Storage

    static let storageKey = "monolith.coachFeedHidden.v1"

    static func isHidden(_ id: String, now: Date = .now, _ d: UserDefaults = .standard) -> Bool {
        let map = d.dictionary(forKey: storageKey) as? [String: Double] ?? [:]
        return map[id].map { $0 > now.timeIntervalSince1970 } ?? false
    }

    static func hide(_ id: String, days: Double, now: Date = .now, _ d: UserDefaults = .standard) {
        var map = d.dictionary(forKey: storageKey) as? [String: Double] ?? [:]
        map = map.filter { $0.value > now.timeIntervalSince1970 }
        map[id] = now.addingTimeInterval(days * 86_400).timeIntervalSince1970
        d.set(map, forKey: storageKey)
    }
}
