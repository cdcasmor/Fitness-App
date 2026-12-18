import XCTest
@testable import Monolith

final class SplitKindTests: XCTestCase {
    func testNamesWin() {
        XCTAssertEqual(SplitKind.infer(labels: ["UPPER A", "LOWER A", "UPPER B", "LOWER B"], patterns: []), .upperLower)
        XCTAssertEqual(SplitKind.infer(labels: ["PUSH", "PULL", "LEGS"], patterns: []), .pushPullLegs)
        XCTAssertEqual(SplitKind.infer(labels: ["UPPER", "LOWER", "PUSH", "PULL", "LEGS"], patterns: []), .upperLowerPPL)
        XCTAssertEqual(SplitKind.infer(labels: ["FULL BODY A", "FULL BODY B"], patterns: []), .fullBody)
    }

    func testPatternsWhenNamesSayNothing() {
        let upper: [Pattern] = [.horizontalPush, .horizontalPull, .verticalPush, .elbowFlexion]
        let lower: [Pattern] = [.squat, .hinge, .calf, .core]
        let full: [Pattern] = [.squat, .horizontalPush, .horizontalPull, .hinge]
        XCTAssertEqual(SplitKind.infer(labels: ["DAY 1", "DAY 2"], patterns: [upper, lower]), .upperLower)
        XCTAssertEqual(SplitKind.infer(labels: ["A", "B", "C"], patterns: [full, full, full]), .fullBody)
        XCTAssertEqual(SplitKind.infer(labels: ["1", "2", "3"],
                                       patterns: [[.horizontalPush, .verticalPush, .elbowExtension], [.horizontalPull, .verticalPull], lower]),
                       .pushPullLegs)
        XCTAssertEqual(SplitKind.infer(labels: ["1", "2"], patterns: [full, upper]), .hybrid)
    }

    func testDayTypeIgnoresCore() {
        XCTAssertEqual(SplitKind.day([.squat, .hinge, .core, .core]), .lower)
        XCTAssertEqual(SplitKind.day([.core]), .full)
    }

    func testKnownRawValuesMatchTheServerEnum() {
        // packages/schemas SplitType: keep in step.
        XCTAssertEqual(SplitKind.allCases.map(\.rawValue),
                       ["full_body", "upper_lower", "push_pull_legs", "upper_lower_ppl", "body_part", "hybrid", "other"])
    }

    func testBlockProgress() {
        let p = BlockProgress(completedSessions: 5, daysPerWeek: 4)
        XCTAssertEqual(p.week, 2)
        XCTAssertEqual(p.done, 5)
        XCTAssertEqual(p.total, 24)
        XCTAssertFalse(p.isDeload)
        XCTAssertTrue(BlockProgress(completedSessions: 21, daysPerWeek: 4).isDeload)
        XCTAssertEqual(BlockProgress(completedSessions: 24, daysPerWeek: 4).week, 1) // next block starts
    }
}
