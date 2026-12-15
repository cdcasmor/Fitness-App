import XCTest
@testable import Monolith

final class QuickSessionTests: XCTestCase {
    func testQuickSessionsAppearUnderQuickFilter() {
        let all = LibraryCatalog.allProtocols(goal: .hypertrophy, daysPerWeek: 4)
        let quick = LibraryCatalog.filterProtocols(all, category: .quick, query: "")
        XCTAssertTrue(QuickSessionCatalog.items.allSatisfy { q in quick.contains { $0.id == q.id } })
        XCTAssertTrue(quick.allSatisfy { $0.sessionIndex == nil })
    }

    func testStrengthAndEnduranceFiltersReturnItems() {
        let all = LibraryCatalog.allProtocols(goal: .hypertrophy, daysPerWeek: 4)
        XCTAssertFalse(LibraryCatalog.filterProtocols(all, category: .strength, query: "").isEmpty)
        XCTAssertFalse(LibraryCatalog.filterProtocols(all, category: .endurance, query: "").isEmpty)
    }

    func testYogaSearchFindsYogaFlow() {
        let all = LibraryCatalog.allProtocols(goal: .hypertrophy, daysPerWeek: 4)
        let hits = LibraryCatalog.filterProtocols(all, category: .all, query: "yoga")
        XCTAssertTrue(hits.contains { $0.id == "quick_yoga" })
    }

    func testClockFormatting() {
        XCTAssertEqual(QuickSessionPlayer.clock(0), "00:00")
        XCTAssertEqual(QuickSessionPlayer.clock(125), "02:05")
    }
}
