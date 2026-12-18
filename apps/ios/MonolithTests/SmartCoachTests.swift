import Foundation
import Testing
@testable import Monolith

@Suite("Adaptive calories, plateaus, patterns, coach feed")
struct SmartCoachTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func day(_ n: Int) -> Date { now.addingTimeInterval(Double(n) * 86_400) }

    @Test func adaptiveCaloriesSuggestsLessWhenLosingTooSlowly() {
        // 80 kg, losing 0.1 kg/week on 2,400 kcal; plan is −0.5 %/week (−0.4 kg).
        let weights = (0..<20).map { (day(-20 + $0), 80 - 0.1 / 7 * Double($0)) }
        let intake = (0..<20).map { (day(-20 + $0), 2400) }
        let s = AdaptiveCalories.suggest(weights: weights, intake: intake, currentTarget: 2400, ratePctBw: -0.5, now: now)
        #expect(s != nil)
        #expect(s!.estimatedBurn >= 2490 && s!.estimatedBurn <= 2530)  // 2400 + 0.1/7 × 7700 ≈ 2510
        #expect(s!.suggestedTarget == 2100)                            // ideal ≈ 2070, capped at −300
    }

    @Test func adaptiveCaloriesWaitsForEnoughData() {
        let weights = (0..<6).map { (day(-6 + $0), 80.0) }
        let intake = (0..<6).map { (day(-6 + $0), 2400) }
        #expect(AdaptiveCalories.suggest(weights: weights, intake: intake, currentTarget: 2400, ratePctBw: 0, now: now) == nil)
    }

    @Test func plateauNeedsThreeSessionsWithoutBeatingTheEarlierBest() {
        func rec(_ n: Int, _ load: Double) -> HistoryMetrics.SessionRecord {
            .init(label: "A", startedAt: day(n), endedAt: day(n), sets: [LoggedSet(exerciseId: "bench", setIndex: 0, loadKg: load, reps: 5, rpe: 8)])
        }
        let lookup: StrengthProgress.Lookup = { _ in (name: "Bench press", pattern: Pattern.horizontalPush) }
        let stalled = [rec(0, 80), rec(3, 90), rec(6, 88), rec(9, 90), rec(12, 89)]
        #expect(Plateau.stalls(records: stalled, programIds: ["bench"], lookup: lookup).map(\.name) == ["Bench press"])
        let moving = stalled + [rec(15, 92.5)]
        #expect(Plateau.stalls(records: moving, programIds: ["bench"], lookup: lookup).isEmpty)
        #expect(Plateau.stalls(records: stalled, programIds: ["squat"], lookup: lookup).isEmpty)
    }

    @Test func patternNeedsBothGroupsAndAFivePercentEffect() {
        let yes = (0..<5).map { (day($0), 1.08) }, no = (5..<10).map { (day($0), 1.0) }
        let split: (Date) -> Bool? = { d in d < day(5) }
        #expect(abs((PersonalPatterns.effect(yes + no, split: split) ?? 0) - 0.08) < 0.0001)
        let small = (0..<5).map { (day($0), 1.02) } + no
        #expect(PersonalPatterns.effect(small, split: split) == nil)
        #expect(PersonalPatterns.effect(Array(yes.prefix(3)) + no, split: split) == nil)
    }

    @Test func feedOrdersAndHides() {
        let stall = Plateau.Stall(exerciseId: "bench", name: "Bench", bestE1RMKg: 100)
        let m = Milestones.Milestone(id: "workouts-10", title: "10 workouts", detail: "", symbol: "x", achievedAt: now, progress: 1)
        let old = Milestones.Milestone(id: "workouts-1", title: "First", detail: "", symbol: "x", achievedAt: day(-30), progress: 1)
        let items = CoachFeed.items(rule: true, calories: nil, stalls: [stall], milestones: [m, old], patterns: [],
                                    hidden: { $0 == "plateau-bench" }, now: now)
        #expect(items.map(\.id) == ["rule", "milestone-workouts-10"])
    }
}
