import XCTest
@testable import Monolith

final class NumericEntryTests: XCTestCase {
    func testWeight() {
        XCTAssertEqual(NumericEntry.sanitize("6595", kind: .load), "659")
        XCTAssertEqual(NumericEntry.sanitize("102.5", kind: .load), "102.5")
        XCTAssertEqual(NumericEntry.sanitize("22,5", kind: .load), "22.5")
    }

    func testReps() {
        XCTAssertEqual(NumericEntry.sanitize("123", kind: .reps), "12")
        XCTAssertEqual(NumericEntry.sanitize("8", kind: .reps), "8")
    }

    func testRpeAddsDecimalPoint() {
        XCTAssertEqual(NumericEntry.sanitize("8", kind: .rpe), "8") // no early point (17 Dec)
        XCTAssertEqual(NumericEntry.sanitize("75", kind: .rpe), "7.5")
        XCTAssertEqual(NumericEntry.sanitize("15", kind: .rpe), "1.5")
        XCTAssertEqual(NumericEntry.rpeValue("7"), 7)
        XCTAssertEqual(NumericEntry.rpeValue("7.8"), 8)
        XCTAssertEqual(NumericEntry.rpeValue("7.3"), 7.5)
        XCTAssertNil(NumericEntry.rpeValue("0"))
        XCTAssertEqual(NumericEntry.sanitize("8.5", kind: .rpe), "8.5")
        XCTAssertEqual(NumericEntry.sanitize("1", kind: .rpe), "1")
        XCTAssertEqual(NumericEntry.sanitize("10", kind: .rpe), "10")
        XCTAssertEqual(NumericEntry.sanitize("105", kind: .rpe), "10")
        XCTAssertEqual(NumericEntry.sanitize("8.55", kind: .rpe), "8.5")
        XCTAssertEqual(NumericEntry.sanitize("8", kind: .rpe, growing: false), "8") // backspace over the point
    }
}
