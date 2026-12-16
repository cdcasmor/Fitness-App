import XCTest
@testable import Monolith

final class NutritionWeekTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/London")!
        return c
    }()

    private func day(_ d: Int, _ h: Int = 12) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h))! }

    func testWeekBucketsAndPace() {
        // Wed 16 Dec 2026; Mon 14, Tue 15, Wed 16
        let s = NutritionWeek.summary(entries: [(day(14), 2000), (day(15), 2500), (day(16), 1000), (day(13), 9999)],
                                      dailyTarget: 2500, now: day(16, 20), calendar: cal)
        XCTAssertEqual(s.perDay, [2000, 2500, 1000, 0, 0, 0, 0])
        XCTAssertEqual(s.targetToDate, 7500)
        XCTAssertEqual(s.pace, -2000)
        XCTAssertEqual(s.paceText, "2000 kcal behind target so far")
    }

    func testWaterGoal() {
        XCTAssertEqual(NutritionWeek.waterGoalMl(weightKg: 80), 2750)
        XCTAssertEqual(NutritionWeek.waterGoalMl(weightKg: 0), 2500)
        XCTAssertEqual(NutritionWeek.waterGoalMl(weightKg: 150), 4000)
    }
}
