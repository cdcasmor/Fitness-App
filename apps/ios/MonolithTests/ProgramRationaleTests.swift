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

    func testSplitNames() {
        XCTAssertEqual(ProgramRationale.split(daysPerWeek: 4, sessionCount: 4), "Upper / Lower, twice a week")
        XCTAssertEqual(ProgramRationale.split(daysPerWeek: 3, sessionCount: 3), "Full body, three sessions")
    }
}
