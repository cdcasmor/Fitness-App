import XCTest
@testable import Monolith

final class SecondPlanTests: XCTestCase {
    func testEveryRotationIdExistsInCatalog() {
        let ids = Set(AlternativesCatalog.items.map(\.id))
        for plan in SecondPlan.allCases { XCTAssertTrue(plan.rotation.allSatisfy(ids.contains), plan.rawValue) }
    }

    func testRotationAdvancesOnlyOnPlanSessions() {
        let plan = SecondPlan.conditioning
        XCTAssertEqual(plan.nextSession(completedIds: [])?.id, "alt_boxing")
        XCTAssertEqual(plan.nextSession(completedIds: ["alt_boxing", "alt_pilates"])?.id, "alt_row")
        XCTAssertEqual(plan.nextSession(completedIds: ["alt_boxing", "alt_row", "alt_hiit"])?.id, "alt_boxing")
    }

    func testWeekProgressCountsThisWeekOnly() {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 16))!
        let lastWeek = cal.date(byAdding: .day, value: -8, to: now)!
        let p = SecondPlan.weekProgress(logDates: [now, lastWeek], target: 3, now: now, calendar: cal)
        XCTAssertEqual(p.done, 1)
        XCTAssertEqual(p.target, 3)
    }
}
