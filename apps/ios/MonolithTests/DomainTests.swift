import Foundation
import Testing
@testable import Monolith

struct CheckInRulesTests {
    @Test func easyAndNotSoreAddsASet() {
        #expect(CheckInRules.nextSets(current: 3, soreness: Soreness.none, difficulty: .tooEasy) == 4)
    }
    @Test func tooMuchOrVerySoreRemovesASet() {
        #expect(CheckInRules.nextSets(current: 3, soreness: Soreness.none, difficulty: .tooMuch) == 2)
        #expect(CheckInRules.nextSets(current: 3, soreness: .verySore, difficulty: .tooEasy) == 2)
    }
    @Test func staysWithinTwoToFive() {
        #expect(CheckInRules.nextSets(current: 5, soreness: Soreness.none, difficulty: .tooEasy) == 5)
        #expect(CheckInRules.nextSets(current: 2, soreness: .verySore, difficulty: .tooMuch) == 2)
    }
    @Test func skippedCheckInChangesNothing() {
        #expect(CheckInRules.nextSets(current: 3, soreness: .verySore, difficulty: nil) == 3)
    }
}

struct SwapEstimatorTests {
    @Test func sameMovementPatternAndOwnedEquipmentOnly() throws {
        let bench = try #require(ExerciseCatalog.exercise("bench_bb"))
        let alts = SwapEstimator.alternatives(for: bench, owned: [.dumbbell, .machine])
        #expect(alts.allSatisfy { $0.pattern == .horizontalPush })
        #expect(alts.allSatisfy { [.dumbbell, .machine].contains($0.equipment) })
        #expect(!alts.contains { $0.id == "bench_bb" })
    }
    @Test func barbellToDumbbellEstimateIsRounded() {
        #expect(SwapEstimator.estimateLoad(100, from: .barbell, to: .dumbbell) == 34)
        #expect(SwapEstimator.estimateLoad(100, from: .barbell, to: .bodyweight) == 0)
    }
    @Test func roundingMatchesEngine() {
        #expect(Rounding.nearest(100 * 1.025, increment: 2.5) == 102.5)
        #expect(Rounding.nearest(10.5, increment: 2) == 10)
    }
}

struct ProgramTests {
    @Test func weekCyclesThroughSixWithDeload() {
        #expect(Mesocycle.week(completedSessions: 0, daysPerWeek: 4) == 1)
        #expect(Mesocycle.week(completedSessions: 20, daysPerWeek: 4) == 6)
        #expect(Mesocycle.week(completedSessions: 24, daysPerWeek: 4) == 1)
    }
    @Test func programRespectsEquipment() {
        let plan = ProgramTemplate.build(owned: [.dumbbell])
        #expect(!plan.isEmpty)
        let usable = plan.compactMap { ExerciseCatalog.exercise($0.exerciseId) }
            .filter { $0.equipment == .dumbbell }
        #expect(usable.count > plan.count / 2)
    }
    @Test func worstSetDrivesProgression() {
        let sets = [LoggedSet(exerciseId: "x", setIndex: 0, loadKg: 100, reps: 6, rpe: 8),
                    LoggedSet(exerciseId: "x", setIndex: 1, loadKg: 100, reps: 5, rpe: 9)]
        let p = SessionSummary.performance(of: sets)
        #expect(p?.reps == 5)
        #expect(p?.avgRpe == 8.5)
    }
}

struct NutritionTests {
    @Test func withinTenPercentIsGreen() {
        #expect(NutritionDays.withinTarget(2200, target: 2000))
        #expect(!NutritionDays.withinTarget(2300, target: 2000))
        #expect(!NutritionDays.withinTarget(0, target: 2000))
        #expect(!NutritionDays.withinTarget(2000, target: 0))
    }
}

struct OnboardingTests {
    @Test func under18IsBlocked() {
        let d = OnboardingDraft()
        d.dob = Calendar.current.date(byAdding: .year, value: -17, to: .now)!
        #expect(!d.isAdult)
        d.dob = Calendar.current.date(byAdding: .year, value: -30, to: .now)!
        #expect(d.isAdult)
    }
}
