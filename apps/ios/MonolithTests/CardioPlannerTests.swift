import XCTest
@testable import Monolith

final class CardioPlannerTests: XCTestCase {
    func testCutGetsFourSessionsWithOneInterval() {
        let plan = CardioPlanner.weeklyPlan(goal: .cut, experience: .intermediate)
        XCTAssertEqual(plan.count, 4)
        XCTAssertEqual(plan.filter { $0.kind == .intervals }.count, 1)
    }

    func testBulkIsLightAndBeginnerNeverZero() {
        XCTAssertEqual(CardioPlanner.weeklyPlan(goal: .bulk, experience: .intermediate).count, 1)
        XCTAssertEqual(CardioPlanner.weeklyPlan(goal: .bulk, experience: .beginner).count, 1)
        XCTAssertEqual(CardioPlanner.weeklyMinutes(goal: .bulk, experience: .intermediate), 20)
    }

    func testBeginnerRecompDropsTheIntervalFirst() {
        let plan = CardioPlanner.weeklyPlan(goal: .recomp, experience: .beginner)
        XCTAssertEqual(plan.count, 2)
        XCTAssertTrue(plan.allSatisfy { $0.kind == .zone2 })
    }

    func testAdvancedAddsFiveMinutes() {
        XCTAssertEqual(CardioPlanner.weeklyMinutes(goal: .maintain, experience: .advanced), 70)
    }

    func testWarmUpRampPercentagesRoundTo2_5kg() {
        let w = CardioPlanner.warmUp(firstExerciseName: "Bench", workingKg: 100)
        XCTAssertTrue(w.last!.contains("40 kg × 8, 60 kg × 5, 80 kg × 3"))
    }

    func testCardioRaisesTdee() {
        var input = TdeeInput(weightKg: 80, heightCm: 180, ageYears: 30, sex: .male, jobActivity: .desk,
                              dailySteps: 7500, trainingDaysPerWeek: 4, sessionLengthMin: 60,
                              experience: .intermediate, bodyGoal: .maintain, weeklyRatePctBw: 0)
        let base = TdeeCalculator.calculate(input).tdeeKcal
        input.cardioMinutesPerWeek = 120
        XCTAssertGreaterThan(TdeeCalculator.calculate(input).tdeeKcal, base)
    }
}
