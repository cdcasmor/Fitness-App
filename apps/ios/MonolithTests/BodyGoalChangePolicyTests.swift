import XCTest
@testable import Monolith

final class BodyGoalChangePolicyTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func daysAgo(_ d: Double) -> Date { now.addingTimeInterval(-d * 86_400) }

    func testFreeGetsOneChangePer30Days() {
        XCTAssertEqual(BodyGoalChangePolicy.decision(tier: .free, history: [], now: now), .allowed(remaining: 0))
        XCTAssertEqual(BodyGoalChangePolicy.decision(tier: .free, history: [daysAgo(10)], now: now),
                       .blocked(nextAllowed: daysAgo(10).addingTimeInterval(30 * 86_400)))
        XCTAssertEqual(BodyGoalChangePolicy.decision(tier: .free, history: [daysAgo(31)], now: now), .allowed(remaining: 0))
    }

    func testPremiumGetsFour() {
        let three = [daysAgo(1), daysAgo(5), daysAgo(9)]
        XCTAssertEqual(BodyGoalChangePolicy.decision(tier: .premium, history: three, now: now), .allowed(remaining: 0))
        XCTAssertEqual(BodyGoalChangePolicy.decision(tier: .premium, history: three + [daysAgo(20)], now: now),
                       .blocked(nextAllowed: daysAgo(20).addingTimeInterval(30 * 86_400)))
    }

    func testTestersAreUnlimited() {
        let many = (0..<20).map { daysAgo(Double($0)) }
        XCTAssertEqual(BodyGoalChangePolicy.decision(tier: .tester, history: many, now: now), .allowed(remaining: nil))
    }

    func testRecordKeepsOnlyTheWindow() {
        let defaults = UserDefaults(suiteName: "BodyGoalChangePolicyTests")!
        defaults.removePersistentDomain(forName: "BodyGoalChangePolicyTests")
        BodyGoalChangePolicy.record(daysAgo(40), defaults)
        BodyGoalChangePolicy.record(now, defaults)
        XCTAssertEqual(BodyGoalChangePolicy.history(defaults).count, 1)
    }

    func testPhotoDueAfterSevenDays() {
        let set = ProgressPhotoSet(id: UUID(), date: daysAgo(3), angles: [])
        XCTAssertFalse(ProgressPhotoStore.isDue(existing: [set], now: now))
        XCTAssertTrue(ProgressPhotoStore.isDue(existing: [ProgressPhotoSet(id: UUID(), date: daysAgo(7), angles: [])], now: now))
        XCTAssertTrue(ProgressPhotoStore.isDue(existing: [], now: now))
    }
}
