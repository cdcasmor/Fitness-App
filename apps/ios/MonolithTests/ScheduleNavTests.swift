import XCTest
@testable import Monolith

final class ScheduleNavTests: XCTestCase {
    func testSkipMovesToTheNextSession() {
        XCTAssertEqual(ScheduleNav.today(completed: ScheduleNav.skipToday(completed: 4), count: 4), 1)
    }

    func testJumpGoesForwardOnly() {
        XCTAssertEqual(ScheduleNav.jump(to: 2, completed: 5, count: 4), 6)  // today 1 → 2
        XCTAssertEqual(ScheduleNav.jump(to: 0, completed: 5, count: 4), 8)  // today 1 → wraps to 0
        XCTAssertEqual(ScheduleNav.jump(to: 1, completed: 5, count: 4), 5)  // already today
    }

    func testUpNextThisWeek() {
        XCTAssertEqual(ScheduleNav.upNext(completed: 0, count: 4, daysPerWeek: 4, doneThisWeek: 0), [1, 2, 3])
        XCTAssertEqual(ScheduleNav.upNext(completed: 3, count: 4, daysPerWeek: 4, doneThisWeek: 2), [0])
        XCTAssertEqual(ScheduleNav.upNext(completed: 3, count: 4, daysPerWeek: 4, doneThisWeek: 3), [])
    }
}
