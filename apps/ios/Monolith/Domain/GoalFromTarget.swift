import Foundation

/// The body goal follows the target (owner, 22 Dec; D-74). With a target weight or body-fat %, the goal and the
/// weekly pace come from the gap between now and the target; without one, the lifter picks a general goal. Pure.
enum GoalFromTarget {
    /// Within ±2% of current weight counts as "hold weight".
    static let holdBandPct = 2.0
    /// Body-fat targets this many points under the current reading make a hold-weight goal a recomp.
    static let recompBfPoints = 2.0

    struct Resolution: Equatable, Sendable {
        let goal: BodyGoal
        let ratePctBw: Double
        /// The weight the plan aims at (given, or worked out from a body-fat target at today's lean mass).
        let targetKg: Double
        /// Weeks to the target at that pace; nil when holding weight.
        let weeks: Int?
        /// One plain sentence on why.
        let reason: String
    }

    /// Target weight: the one given, else the weight that a body-fat target means at today's lean mass
    /// (lean = weight × (1 − bf); target = lean ÷ (1 − target bf)).
    static func targetWeight(currentKg: Double, currentBfPct: Double?, targetKg: Double?, targetBfPct: Double?) -> Double? {
        if let targetKg, targetKg > 0 { return targetKg }
        guard let bf = currentBfPct, let tbf = targetBfPct, bf > 0, bf < 70, tbf > 0, tbf < 70 else { return nil }
        let lean = currentKg * (1 - bf / 100)
        return (lean / (1 - tbf / 100) * 10).rounded() / 10
    }

    /// `preferredRate`: the pace the lifter chose, kept when it points the right way.
    static func resolve(currentKg: Double, currentBfPct: Double?, targetKg: Double?, targetBfPct: Double?,
                        preferredRate: Double? = nil) -> Resolution? {
        guard currentKg > 0,
              let target = targetWeight(currentKg: currentKg, currentBfPct: currentBfPct,
                                         targetKg: targetKg, targetBfPct: targetBfPct) else { return nil }
        let gapPct = (target - currentKg) / currentKg * 100
        let goal: BodyGoal
        if gapPct < -holdBandPct {
            goal = .cut
        } else if gapPct > holdBandPct {
            goal = .leanBulk
        } else if let bf = currentBfPct, let tbf = targetBfPct, tbf <= bf - recompBfPoints {
            goal = .recomp
        } else {
            goal = .maintain
        }
        let rate: Double = {
            guard goal == .cut || goal == .leanBulk else { return goal.defaultRatePctBw }
            if let r = preferredRate, goal.ratePresetsPctBw.contains(where: { abs($0 - r) < 0.001 }) { return r }
            return goal.defaultRatePctBw
        }()
        let weeks: Int? = rate == 0 ? nil
            : Int((abs(target - currentKg) / (currentKg * abs(rate) / 100)).rounded(.up))
        let kg = String(format: "%.1f", abs(target - currentKg))
        let reason = switch goal {
        case .cut: "Your target is \(kg) kg below today's weight, so the plan is a cut."
        case .leanBulk: "Your target is \(kg) kg above today's weight, so the plan is a lean bulk."
        case .recomp: "Your weight target is close to today's, with lower body fat, so the plan is a recomp."
        default: "Your target is within 2% of today's weight, so the plan holds weight."
        }
        return Resolution(goal: goal, ratePctBw: rate, targetKg: target, weeks: weeks, reason: reason)
    }
}
