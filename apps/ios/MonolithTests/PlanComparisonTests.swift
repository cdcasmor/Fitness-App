import XCTest
@testable import Monolith

final class PlanComparisonTests: XCTestCase {
    private func ex(_ n: String, _ p: Int, _ d: Int, rpe: Double? = 8.5, skipped: Bool = false) -> PlanComparison.Exercise {
        .init(name: n, plannedSets: p, doneSets: d, targetRpe: 8.5, avgRpe: rpe, skipped: skipped)
    }

    func testOnPlan() {
        let r = PlanComparison.report([ex("Bench", 3, 3), ex("Row", 3, 3)])
        XCTAssertEqual(r.verdict, "On plan")
        XCTAssertEqual(r.extraSets, 0)
        XCTAssertTrue(r.notes.contains { $0.hasPrefix("Effort on target") })
    }

    func testExtraSetsAndSkippedAndEasyEffort() {
        let r = PlanComparison.report([ex("Bench", 3, 5, rpe: 7), ex("Curl", 2, 0, rpe: nil, skipped: true)])
        XCTAssertEqual(r.extraSets, 2)
        XCTAssertEqual(r.skipped, ["Curl"])
        XCTAssertEqual(r.missedSets, 0)
        XCTAssertTrue(r.notes.contains { $0.contains("ran easy") })
    }

    func testShortSession() {
        XCTAssertEqual(PlanComparison.report([ex("Bench", 3, 1), ex("Row", 3, 0)]).verdict, "Short session")
    }
}
