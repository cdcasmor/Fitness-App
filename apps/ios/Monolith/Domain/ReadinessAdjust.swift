import Foundation

/// Swift mirror of packages/nsod/src/readiness-apply.ts (NSOD v2, D-35/D-42).
/// Adjusts today's prescription only; progression never sees it. Deload week wins.
enum ReadinessAdjust {
    enum Rule: String, Sendable { case none = "NONE", deload = "READINESS_DELOAD", surplus = "READINESS_SURPLUS" }
    struct Target: Equatable, Sendable { var sets: Int; var repsTarget: Int; var loadKg: Double; var incrementKg: Double }

    static let deloadFactor = 0.85
    static let maxSets = 5

    static func apply(_ t: Target, deload: Bool, surplus: Bool, deloadWeek: Bool) -> (rule: Rule, target: Target) {
        if deloadWeek { return (.none, t) }
        if deload {
            var out = t
            if t.loadKg > 0, t.incrementKg > 0 {
                out.loadKg = min(t.loadKg, Rounding.nearest(t.loadKg * deloadFactor, increment: t.incrementKg))
            }
            return (.deload, out)
        }
        if surplus, t.sets < maxSets {
            var out = t
            out.sets += 1
            return (.surplus, out)
        }
        return (.none, t)
    }

    /// The rule for today from the current readiness result, if any.
    static func rule(for result: Readiness.Result?, deloadWeek: Bool) -> Rule {
        guard let r = result, r.state == .ready, !deloadWeek else { return .none }
        return r.deload ? .deload : (r.surplus ? .surplus : .none)
    }
}
