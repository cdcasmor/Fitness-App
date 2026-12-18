import Foundation
import SwiftData
import Testing
@testable import Monolith

/// D-56 ground-truth matrix (owner approved C1–C9 + C10 on 17 Dec 2026). Do not edit expected values.
private let now = Date(timeIntervalSince1970: 1_800_000_000) // Fri 15 Jan 2027

private func session(_ daysAgo: Double, rpe: Double? = 8, target: Double? = 8, diff: Difficulty? = .aboutRight,
                     sore: Soreness? = Soreness.none, pain: String? = nil, index: Int = 0) -> CoachingRules.Session {
    CoachingRules.Session(day: now.addingTimeInterval(-daysAgo * 86_400), sessionIndex: index, avgRpe: rpe,
                          rpeTarget: target, difficulty: diff, soreness: sore, jointPainExerciseId: pain,
                          exerciseIds: ["bench_bb"])
}

private func base() -> CoachingRules.Inputs {
    var i = CoachingRules.Inputs()
    i.readiness = [75, 75, 75, 75, 75, 75, 75]
    i.steps = [8000, 8000, 8000, 8000, 8000, 8000, 8000]
    i.stepGoal = 8000
    i.sessions = [session(5), session(3), session(1)]
    i.completedLastTwoWeeks = [4, 4]
    i.plannedPerWeek = 4
    i.now = now
    return i
}

@Suite("D-56 Coaching rules")
struct CoachingRulesTests {
    @Test func quietWeekSuggestsNothing() {
        #expect(CoachingRules.evaluate(base()) == nil)
    }

    @Test func c1RecoverThreeOfFive() {
        var i = base()
        i.readiness = [75, 75, 50, 75, 40, 53, 80]
        #expect(CoachingRules.evaluate(i)?.action == .deloadNextWeek)
        i.readiness = [75, 75, 50, 75, 40, 54, 80]
        #expect(CoachingRules.evaluate(i)?.rule != .c1EarlyDeload)
        i.readiness = [75, 75, 50, 75, 40, 53, 80]
        i.nextWeekIsDeload = true
        #expect(CoachingRules.evaluate(i)?.rule != .c1EarlyDeload)
    }

    @Test func c2LowReadinessAndHardSessions() {
        var i = base()
        i.readiness = [60, 60, 60, 60, 70, 70, 70]
        i.sessions = [session(5), session(3, rpe: 9), session(1, rpe: 9)]
        #expect(CoachingRules.evaluate(i)?.action == .accessoriesMinusOneSet)
        i.sessions = [session(5), session(3, rpe: 8.5), session(1, rpe: 9)]
        #expect(CoachingRules.evaluate(i) == nil)
    }

    @Test func c3ReadyAllWeekAndEasy() {
        var i = base()
        i.sessions = [session(5, rpe: 6.5), session(3, rpe: 6.5), session(1, rpe: 6.5)]
        #expect(CoachingRules.evaluate(i)?.action == .mainLiftsLoadUp(pct: 2.5))
        i.readiness[3] = 63
        #expect(CoachingRules.evaluate(i) == nil)
        i.readiness[3] = nil
        #expect(CoachingRules.evaluate(i) == nil)
    }

    @Test func c4HighStepsBeforeLegDay() {
        var i = base()
        i.steps = [8000, 8000, 8000, 8000, 12000, 8000, 12000]
        i.nextLowerSessionIndex = 1
        #expect(CoachingRules.evaluate(i)?.action == .legAccessoriesMinusOneSet(sessionIndex: 1))
        i.nextLowerSessionIndex = nil
        #expect(CoachingRules.evaluate(i) == nil)
    }

    @Test func c5LowStepWeek() {
        var i = base()
        i.steps = [4000, 4000, 4000, 4000, 4000, 4000, 4000]
        #expect(CoachingRules.evaluate(i)?.action == .addWalks(count: 3))
        i.steps = [5000, 5000, 5000, 5000, 5000, 5000, 5000]
        #expect(CoachingRules.evaluate(i) == nil)
    }

    @Test func c6JointPainTwiceInARowComesFirst() {
        var i = base()
        i.readiness = [75, 75, 50, 75, 40, 53, 80] // C1 also fires; safety wins
        i.sessions = [session(5), session(3, pain: "squat_bb"), session(1, pain: "squat_bb")]
        #expect(CoachingRules.evaluate(i)?.action == .swapExercise(exerciseId: "squat_bb"))
        i.sessions = [session(5, pain: "squat_bb"), session(3), session(1, pain: "squat_bb")]
        #expect(CoachingRules.evaluate(i)?.rule == .c1EarlyDeload)
    }

    @Test func c7VerySoreTwiceThisWeek() {
        var i = base()
        i.sessions = [session(9, sore: .verySore, index: 0), session(3, sore: .verySore, index: 2),
                      session(1, sore: .verySore, index: 3)]
        #expect(CoachingRules.evaluate(i)?.action == .sessionsMinusOneSet(sessionIndices: [2, 3]))
    }

    @Test func c8ThreeTooEasyInARow() {
        var i = base()
        i.sessions = [session(5, diff: .tooEasy), session(3, diff: .tooEasy), session(1, diff: .tooEasy)]
        #expect(CoachingRules.evaluate(i)?.action == .firstTwoPlusOneSet)
        i.sessions[0].difficulty = .aboutRight
        #expect(CoachingRules.evaluate(i) == nil)
    }

    @Test func c9MissedHalfTwoWeeksRunning() {
        var i = base()
        i.completedLastTwoWeeks = [1, 1]
        #expect(CoachingRules.evaluate(i)?.action == .fewerDays)
        i.completedLastTwoWeeks = [1, 2]
        #expect(CoachingRules.evaluate(i) == nil)
        i.completedLastTwoWeeks = []
        #expect(CoachingRules.evaluate(i) == nil)
    }

    @Test func notNowSilencesForSevenDays() {
        var i = base()
        i.steps = [4000, 4000, 4000, 4000, 4000, 4000, 4000]
        i.snoozedUntil = [.c5LowSteps: now.addingTimeInterval(86_400)]
        #expect(CoachingRules.evaluate(i) == nil)
        i.snoozedUntil = [.c5LowSteps: now.addingTimeInterval(-1)]
        #expect(CoachingRules.evaluate(i)?.rule == .c5LowSteps)
    }

    @Test func c10TooEasyCheckInRaisesMainLiftLoad() {
        // NSOD held the load: +2.5% rounded, at least one increment.
        #expect(CheckInRules.loadAfterTooEasy(difficulty: .tooEasy, block: 1, isDeload: false,
                                              lastKg: 100, targetKg: 100, incrementKg: 2.5) == 102.5)
        #expect(CheckInRules.loadAfterTooEasy(difficulty: .tooEasy, block: 1, isDeload: false,
                                              lastKg: 40, targetKg: 40, incrementKg: 2.5) == 42.5)
        // NSOD already raised it, accessory, deload, or not too easy: unchanged.
        #expect(CheckInRules.loadAfterTooEasy(difficulty: .tooEasy, block: 1, isDeload: false,
                                              lastKg: 100, targetKg: 102.5, incrementKg: 2.5) == nil)
        #expect(CheckInRules.loadAfterTooEasy(difficulty: .tooEasy, block: 2, isDeload: false,
                                              lastKg: 100, targetKg: 100, incrementKg: 2.5) == nil)
        #expect(CheckInRules.loadAfterTooEasy(difficulty: .tooEasy, block: 1, isDeload: true,
                                              lastKg: 100, targetKg: 100, incrementKg: 2.5) == nil)
        #expect(CheckInRules.loadAfterTooEasy(difficulty: .aboutRight, block: 1, isDeload: false,
                                              lastKg: 100, targetKg: 100, incrementKg: 2.5) == nil)
    }

    @MainActor @Test func applyChangesOnlyTheComingWeekWithinLimits() throws {
        let schema = Schema([Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self,
                             PlannedExercise.self, PendingNsodSync.self, WorkoutLog.self, FoodEntry.self])
        let context = ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
        let profile = Profile(experience: .intermediate, daysPerWeek: 4, timezoneId: "UTC", units: .metric, equipment: [])
        context.insert(profile)
        let program = ProgramTemplate.buildProgram(owned: Set(Equipment.allCases), goal: .hypertrophy, daysPerWeek: 4)
        context.insert(program)
        let week2 = program.sortedWeeks.first { $0.weekNumber == 2 }!.sortedDays.flatMap(\.sortedExercises)
        week2.forEach { $0.loadKg = 100; $0.sets = 2 }
        let before1 = program.sortedWeeks[0].sortedDays.flatMap(\.sortedExercises).map(\.sets)

        CoachingApply.apply(.deloadNextWeek, profile: profile, program: program, in: context)
        #expect(week2.allSatisfy { $0.sets == 2 && $0.loadKg == 90 })
        #expect(program.sortedWeeks[0].sortedDays.flatMap(\.sortedExercises).map(\.sets) == before1)

        CoachingApply.apply(.mainLiftsLoadUp(pct: 2.5), profile: profile, program: program, in: context)
        let barbellMain = week2.filter { $0.block == 1 && $0.exerciseId.hasSuffix("_bb") }
        #expect(!barbellMain.isEmpty && barbellMain.allSatisfy { $0.loadKg == 92.5 })
        #expect(week2.filter { $0.block != 1 }.allSatisfy { $0.loadKg == 90 })
    }
}
