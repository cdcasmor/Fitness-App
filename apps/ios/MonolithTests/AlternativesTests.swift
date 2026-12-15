import XCTest
@testable import Monolith

final class AlternativesTests: XCTestCase {
    func testBoxingHasSixRoundsWithRestsBetween() {
        let boxing = AlternativesCatalog.items.first { $0.id == "alt_boxing" }!
        XCTAssertEqual(boxing.timedBlocks.filter { $0.name.hasPrefix("Round") }.count, 6)
        XCTAssertEqual(boxing.timedBlocks.filter(\.isRest).count, 5)
        XCTAssertNil(boxing.sessionIndex)
    }

    func testEveryAlternativeHasTimedBlocksAndPositiveDuration() {
        for item in AlternativesCatalog.items {
            XCTAssertFalse(item.timedBlocks.isEmpty, item.id)
            XCTAssertGreaterThan(item.durationMinutes, 0, item.id)
        }
    }

    func testScheduleShift() {
        XCTAssertEqual(ScheduleShift.completedSessions(after: .replaceAndPush, current: 5), 5)
        XCTAssertEqual(ScheduleShift.completedSessions(after: .replaceAndSkip, current: 5), 6)
        XCTAssertEqual(ScheduleShift.completedSessions(after: .extra, current: 5), 5)
    }

    func testBoxingSearchable() {
        let all = LibraryCatalog.allProtocols(goal: .hypertrophy, daysPerWeek: 4)
        XCTAssertTrue(LibraryCatalog.filterProtocols(all, category: .all, query: "boxing").contains { $0.id == "alt_boxing" })
    }
}
