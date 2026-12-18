import XCTest
@testable import Monolith

final class ProgramRationaleTests: XCTestCase {
    func testSummaryGroupsSessionsAndCountsWeeklySets() {
        let rows = [
            ProgramRationale.Row(sessionIndex: 0, order: 0, name: "Bench", pattern: .horizontalPush, sets: 3, repMin: 3, repMax: 6),
            .init(sessionIndex: 0, order: 1, name: "Row", pattern: .horizontalPull, sets: 3, repMin: 3, repMax: 6),
            .init(sessionIndex: 1, order: 0, name: "Squat", pattern: .squat, sets: 3, repMin: 3, repMax: 6),
        ]
        let s = ProgramRationale.summary(rows: rows, labels: { ["UPPER A", "LOWER A"][$0] }, goal: .hypertrophy,
                                         experience: .intermediate, daysPerWeek: 4)
        XCTAssertEqual(s.sessions.map(\.label), ["UPPER A", "LOWER A"])
        XCTAssertEqual(s.sessions[0].rows.map(\.name), ["Bench", "Row"])
        XCTAssertEqual(s.weeklySets.first { $0.0 == "Horizontal Press" }?.1, 6) // 3 sets × 2 per week
        XCTAssertTrue(s.reasons.contains { $0.contains("Muscle goal") })
        XCTAssertTrue(s.reasons.contains { $0.contains("deload") })
    }

    func testStoredWhyItFitsReplacesTemplatedReasons() {
        let rows = [ProgramRationale.Row(sessionIndex: 0, order: 0, name: "Bench", pattern: .horizontalPush, sets: 3, repMin: 3, repMax: 6)]
        let why = ["You train four days, so upper / lower hits each muscle twice.", "Short sessions keep two lifts per day."]
        let s = ProgramRationale.summary(rows: rows, labels: { _ in "UPPER A" }, goal: .strength, experience: .beginner,
                                         daysPerWeek: 4, sessionLengthMin: 45, storedKind: "upper_lower", storedWhy: why)
        XCTAssertEqual(s.kind, .upperLower)
        XCTAssertEqual(s.split, "Upper / Lower · 4 days · 45 min")
        XCTAssertEqual(s.reasons, why)
        XCTAssertTrue(s.personal)
    }

    func testTemplatedReasonsNameTheInferredSplit() {
        let rows = [
            ProgramRationale.Row(sessionIndex: 0, order: 0, name: "Bench", pattern: .horizontalPush, sets: 3, repMin: 3, repMax: 6),
            .init(sessionIndex: 1, order: 0, name: "Squat", pattern: .squat, sets: 3, repMin: 3, repMax: 6),
        ]
        let s = ProgramRationale.summary(rows: rows, labels: { ["UPPER A", "LOWER A"][$0] }, goal: .hypertrophy,
                                         experience: .intermediate, daysPerWeek: 4, storedKind: "not_a_kind")
        XCTAssertEqual(s.kind, .upperLower)
        XCTAssertFalse(s.personal)
        XCTAssertTrue(s.reasons[0].contains("upper / lower"))
        XCTAssertTrue(s.reasons[0].contains("twice a week"))
    }
}
