import Foundation

/// D-74: with a target, the body goal and pace follow it; without one, the lifter's general goal stands.
extension OnboardingDraft {
    var targetResolution: GoalFromTarget.Resolution? {
        guard hasTarget else { return nil }
        return GoalFromTarget.resolve(currentKg: parsedWeightKg, currentBfPct: currentBfPct,
                                      targetKg: targetWeightKg, targetBfPct: targetBfPct,
                                      preferredRate: weeklyRatePctBw)
    }

    /// Point the goal and pace at the target (keeps a chosen pace when it already points the right way).
    func followTarget() {
        guard let r = targetResolution else { return }
        bodyGoal = r.goal
        weeklyRatePctBw = r.ratePctBw
    }

    /// Saves the target (or clears it for a general goal) next to the body logs.
    func saveTarget() {
        var t = BodyLogStore.shared.targets()
        t.weightKg = hasTarget ? targetWeightKg : nil
        t.bfPct = hasTarget ? targetBfPct : nil
        BodyLogStore.shared.setTargets(t)
    }
}
