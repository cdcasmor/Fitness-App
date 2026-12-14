import XCTest
@testable import Monolith

final class SessionFeedbackTests: XCTestCase {
    func testNoHistoryIsNeverAPR() {
        XCTAssertFalse(SessionFeedback.isPR(loadKg: 100, reps: 5, previousBest: nil))
    }

    func testHeavierSetIsPR() {
        let best = HistoryMetrics.estimated1RM(loadKg: 100, reps: 5)
        XCTAssertTrue(SessionFeedback.isPR(loadKg: 105, reps: 5, previousBest: best))
        XCTAssertFalse(SessionFeedback.isPR(loadKg: 100, reps: 5, previousBest: best))
    }
}
