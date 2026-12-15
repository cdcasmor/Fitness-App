import XCTest
@testable import Monolith

final class GreetingHeaderTests: XCTestCase {
    func testTrainedDaysMapsToMondayBasedIndices() {
        let cal = Calendar(identifier: .iso8601)
        let monday = cal.dateInterval(of: .weekOfYear, for: .now)!.start.addingTimeInterval(3600 * 10)
        let wednesday = monday.addingTimeInterval(86400 * 2)
        let lastWeek = monday.addingTimeInterval(-86400 * 3)
        XCTAssertEqual(GreetingHeader.trainedDays([monday, wednesday, lastWeek], now: wednesday), [0, 2])
    }
}
