import Foundation
import Testing
@testable import Monolith

@Suite("D-74 Goal follows target")
struct GoalFromTargetTests {
    @Test func targetBelowWeightIsACutWithAnEta() {
        // 112.5 kg at 22.4% aiming for 102 kg @ 15%: ~9% to lose.
        let r = GoalFromTarget.resolve(currentKg: 112.5, currentBfPct: 22.4, targetKg: 102, targetBfPct: 15)
        #expect(r?.goal == .cut)
        #expect(r?.ratePctBw == -0.5)
        #expect(r?.weeks == 19)
    }

    @Test func chosenPaceIsKeptWhenItPointsTheRightWay() {
        let r = GoalFromTarget.resolve(currentKg: 112.5, currentBfPct: nil, targetKg: 102, targetBfPct: nil, preferredRate: -0.75)
        #expect(r?.ratePctBw == -0.75)
        let wrongWay = GoalFromTarget.resolve(currentKg: 112.5, currentBfPct: nil, targetKg: 102, targetBfPct: nil, preferredRate: 0.25)
        #expect(wrongWay?.ratePctBw == -0.5)
    }

    @Test func bodyFatTargetBecomesAWeightAtTodaysLeanMass() {
        // lean 112.5 × 0.776 = 87.3 kg; at 15% → 102.7 kg
        #expect(GoalFromTarget.targetWeight(currentKg: 112.5, currentBfPct: 22.4, targetKg: nil, targetBfPct: 15) == 102.7)
        #expect(GoalFromTarget.resolve(currentKg: 112.5, currentBfPct: 22.4, targetKg: nil, targetBfPct: 15)?.goal == .cut)
    }

    @Test func holdWeightWithLowerBodyFatIsARecomp() {
        let r = GoalFromTarget.resolve(currentKg: 80, currentBfPct: 20, targetKg: 79, targetBfPct: 15)
        #expect(r?.goal == .recomp)
        #expect(r?.weeks == nil)
    }

    @Test func targetAboveIsALeanBulkAndNearbyIsMaintain() {
        #expect(GoalFromTarget.resolve(currentKg: 70, currentBfPct: nil, targetKg: 76, targetBfPct: nil)?.goal == .leanBulk)
        #expect(GoalFromTarget.resolve(currentKg: 70, currentBfPct: nil, targetKg: 70.5, targetBfPct: nil)?.goal == .maintain)
    }

    @Test func noUsableTargetMeansNoResolution() {
        #expect(GoalFromTarget.resolve(currentKg: 70, currentBfPct: nil, targetKg: nil, targetBfPct: 15) == nil)
        #expect(GoalFromTarget.resolve(currentKg: 0, currentBfPct: nil, targetKg: 60, targetBfPct: nil) == nil)
    }
}
