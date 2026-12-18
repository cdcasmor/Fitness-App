import Foundation

/// How often the body goal (and so the nutrition targets) can be changed after onboarding (approved 18 Dec):
/// free once per 30 days, Premium 4 per 30 days, testers without limit. Onboarding and "Change my program" set
/// the goal without counting. Targets typed in by hand (Nutrition › Targets › Set manually) are never limited.
/// Kept on this device: the targets maths runs here and costs nothing, so this is a nudge, not a paywall. Pure.
enum BodyGoalChangePolicy {
    static let window: TimeInterval = 30 * 86_400

    static func limit(for tier: AppTier) -> Int? {
        switch tier {
        case .free: 1
        case .premium: 4
        case .tester: nil
        }
    }

    enum Decision: Equatable {
        /// `remaining` after this change; nil = no limit.
        case allowed(remaining: Int?)
        case blocked(nextAllowed: Date)
    }

    static func decision(tier: AppTier, history: [Date], now: Date) -> Decision {
        guard let limit = limit(for: tier) else { return .allowed(remaining: nil) }
        let recent = history.filter { now.timeIntervalSince($0) < window && $0 <= now }.sorted()
        if recent.count < limit { return .allowed(remaining: limit - recent.count - 1) }
        // The oldest change in the window drops out first.
        return .blocked(nextAllowed: recent[recent.count - limit].addingTimeInterval(window))
    }

    // MARK: Storage

    static let storageKey = "monolith.bodyGoalChanges.v1"

    static func history(_ defaults: UserDefaults = .standard) -> [Date] {
        (defaults.array(forKey: storageKey) as? [Double] ?? []).map(Date.init(timeIntervalSince1970:))
    }

    static func record(_ date: Date = .now, _ defaults: UserDefaults = .standard) {
        let kept = history(defaults).filter { date.timeIntervalSince($0) < window } + [date]
        defaults.set(kept.map(\.timeIntervalSince1970), forKey: storageKey)
    }
}
