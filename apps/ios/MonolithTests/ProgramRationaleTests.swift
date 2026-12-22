import XCTest
@testable import Monolith

final class ProgramRationaleTests: XCTestCase {
    func testSummaryGroupsSessionsAndCountsWeeklySets() {
        let rows = [
            ProgramRationale.Row(sessionIndex: 0, order: 0, exerciseId: "bench_bb", name: "Bench",
                                 pattern: .horizontalPush, block: 1, sets: 3, repMin: 6, repMax: 10),
            .init(sessionIndex: 0, order: 1, exerciseId: "row_bb", name: "Row",
                  pattern: .horizontalPull, block: 1, sets: 3, repMin: 6, repMax: 10),
            .init(sessionIndex: 1, order: 0, exerciseId: "squat_bb", name: "Squat",
                  pattern: .squat, block: 1, sets: 3, repMin: 6, repMax: 10),
        ]
        let s = ProgramRationale.summary(rows: rows, labels: { ["UPPER A", "LOWER A"][$0] }, goal: .hypertrophy,
                                         experience: .intermediate, daysPerWeek: 4)
        XCTAssertEqual(s.sessions.map(\.label), ["UPPER A", "LOWER A"])
        XCTAssertEqual(s.sessions[0].rows.map(\.name), ["Bench", "Row"])
        XCTAssertEqual(s.weeklySets.first { $0.0 == "Horizontal Press" }?.1, 6) // 3 sets × 2 per week
        XCTAssertTrue(s.reasons.contains { $0.contains("Muscle goal") && $0.contains("6–10 reps") })
        XCTAssertTrue(s.reasons.contains { $0.contains("deload") })
        XCTAssertEqual(s.weekPlan.count, 6)
        XCTAssertTrue(s.weekPlan.last?.isDeload == true)
    }

    func testFractionalMuscleSetsCountPrimaryFullAndSecondaryHalf() {
        let rows = [
            ProgramRationale.Row(sessionIndex: 0, order: 0, exerciseId: "bench_bb", name: "Bench",
                                 pattern: .horizontalPush, block: 1, sets: 4, repMin: 6, repMax: 10),
            .init(sessionIndex: 0, order: 1, exerciseId: "pushdown", name: "Pushdown",
                  pattern: .elbowExtension, block: 3, sets: 3, repMin: 12, repMax: 15),
        ]
        // 1 session repeated 2x/week => bench_bb: 8 sets Chest (primary), 4 sets Triceps (secondary);
        // pushdown: 6 sets Triceps (primary) => Triceps total = 10.0 (optimal for hypertrophy), Chest = 8.0 (low).
        let s = ProgramRationale.summary(rows: rows, labels: { _ in "UPPER A" }, goal: .hypertrophy,
                                         experience: .intermediate, daysPerWeek: 2)
        let chest = s.weeklyMuscleSets.first { $0.muscle == "Chest" }
        let triceps = s.weeklyMuscleSets.first { $0.muscle == "Triceps" }
        XCTAssertEqual(chest?.sets, 8.0)
        XCTAssertEqual(chest?.status, .low)
        XCTAssertEqual(triceps?.sets, 10.0)
        XCTAssertEqual(triceps?.status, .optimal)
    }

    func testRepRangeCopyMatchesActualPlannedRowsWithoutContradiction() {
        let rows = [
            ProgramRationale.Row(sessionIndex: 0, order: 0, exerciseId: "bench_bb", name: "Bench",
                                 pattern: .horizontalPush, block: 1, sets: 3, repMin: 6, repMax: 10),
            .init(sessionIndex: 0, order: 1, exerciseId: "incline_db", name: "Incline",
                  pattern: .horizontalPush, block: 2, sets: 3, repMin: 8, repMax: 12),
            .init(sessionIndex: 0, order: 2, exerciseId: "curl_db", name: "Curl",
                  pattern: .elbowFlexion, block: 3, sets: 2, repMin: 12, repMax: 15),
        ]
        let s = ProgramRationale.summary(rows: rows, labels: { _ in "UPPER A" }, goal: .hypertrophy,
                                         experience: .intermediate, daysPerWeek: 4, storedPeriodization: "double_progression")
        XCTAssertEqual(s.periodizationLabel, "Double progression")
        XCTAssertTrue(s.reasons.contains { $0.contains("main lifts in 6–10 reps, accessories in 8–15 reps") })
    }

    func testStoredWhyItFitsReplacesTemplatedReasons() {
        let rows = [ProgramRationale.Row(sessionIndex: 0, order: 0, name: "Bench", pattern: .horizontalPush, sets: 3, repMin: 3, repMax: 5)]
        let why = ["You train four days, so upper / lower hits each muscle twice.", "Short sessions keep two lifts per day."]
        let s = ProgramRationale.summary(rows: rows, labels: { _ in "UPPER A" }, goal: .strength, experience: .beginner,
                                         daysPerWeek: 4, sessionLengthMin: 45, storedKind: "upper_lower", storedWhy: why)
        XCTAssertEqual(s.kind, .upperLower)
        XCTAssertEqual(s.split, "Upper / Lower · 4 days · 45 min")
        // The week's structure always leads (22 Dec); the AI's own reasons follow.
        XCTAssertEqual(s.reasons, ["4 days a week on upper / lower. Upper A: each session 4× a week."] + why)
        XCTAssertTrue(s.personal)
    }

    func testTemplatedReasonsNameTheInferredSplit() {
        let rows = [
            ProgramRationale.Row(sessionIndex: 0, order: 0, name: "Bench", pattern: .horizontalPush, sets: 3, repMin: 6, repMax: 10),
            .init(sessionIndex: 1, order: 0, name: "Squat", pattern: .squat, sets: 3, repMin: 6, repMax: 10),
        ]
        let s = ProgramRationale.summary(rows: rows, labels: { ["UPPER A", "LOWER A"][$0] }, goal: .hypertrophy,
                                         experience: .intermediate, daysPerWeek: 4, storedKind: "not_a_kind")
        XCTAssertEqual(s.kind, .upperLower)
        XCTAssertFalse(s.personal)
        XCTAssertTrue(s.reasons[0].contains("upper / lower"))
        XCTAssertTrue(s.reasons[0].contains("Upper A · Lower A: each session 2× a week"))
    }
}

import Testing

@Suite("Week structure and mesocycle (22 Dec)")
struct WeekStructureAndMesocycleTests {
    @Test func upperLowerSixDaysSaysEachHalfThreeTimes() {
        let s = ProgramRationale.weekStructure(
            labels: ["UPPER A", "LOWER A", "UPPER B", "LOWER B", "UPPER C", "LOWER C"], daysPerWeek: 6)
        #expect(s == "Upper A · Lower A · Upper B · Lower B · Upper C · Lower C: upper and lower body each 3× a week")
    }

    @Test func fourDayUpperLowerTwiceAWeek() {
        let s = ProgramRationale.weekStructure(labels: ["UPPER A", "LOWER A", "UPPER B", "LOWER B"], daysPerWeek: 4)
        #expect(s.hasSuffix("upper and lower body each 2× a week"))
    }

    @Test func distinctSessionsRepeatedTwice() {
        let s = ProgramRationale.weekStructure(labels: ["PUSH", "PULL", "LEGS"], daysPerWeek: 6)
        #expect(s == "Push · Pull · Legs: each session 2× a week")
    }

    @Test func effortRisesThenDeloads() {
        let weeks = Mesocycle.outline(experience: .intermediate, goal: .strength)
        #expect(weeks.map(\.mainRpe) == [7, 7.5, 8, 8.5, 9, 6])
        #expect(weeks.last?.isDeload == true)
        #expect(weeks.map(\.phase) == ["Accumulation", "Accumulation", "Progression", "Progression", "Overreach", "Deload"])
    }

    @Test func beginnersStopShortOfFailure() {
        #expect(Mesocycle.outline(experience: .beginner, goal: .hypertrophy).map(\.mainRpe) == [7, 7, 7.5, 8, 8.5, 6])
    }

    @Test func hypertrophyAccessoriesGoHalfAPointHarder() {
        #expect(Mesocycle.rpe(week: 5, repMax: 12, experience: .advanced, goal: .hypertrophy) == 9.5)
        #expect(Mesocycle.rpe(week: 5, repMax: 6, experience: .advanced, goal: .hypertrophy) == 9)
        #expect(Mesocycle.rpe(week: 5, repMax: 12, experience: .advanced, goal: .strength) == 9)
        #expect(Mesocycle.rpe(week: 6, repMax: 12, experience: .advanced, goal: .hypertrophy) == 6)
    }

    @Test func overviewTextComesFromTheSameTable() {
        let plan = ProgramRationale.weekPlan(experience: .intermediate, goal: .strength)
        #expect(plan.first?.rpeRange == "RPE 7 · 3 in reserve")
        #expect(plan.last?.rpeRange == "RPE 6 · light")
        #expect(plan.allSatisfy { !$0.focus.isEmpty })
    }
}
