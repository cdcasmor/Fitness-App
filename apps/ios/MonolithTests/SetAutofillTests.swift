import XCTest
@testable import Monolith

final class SetAutofillTests: XCTestCase {
    private func row(_ load: Double?, reps: Int = 5, rpe: Double = 8, done: Bool = false, touched: Bool = false) -> SetAutofill.Row {
        .init(load: load, reps: reps, rpe: rpe, done: done, touched: touched)
    }

    func testTypingAWeightCopiesItDownToUntouchedSets() {
        let rows = [row(100, touched: true), row(nil), row(90, touched: true), row(nil)]
        let out = SetAutofill.copyLoadDown(rows, from: 0)
        XCTAssertEqual(out.map(\.load), [100, 100, 90, 100])
    }

    func testSameRepsAndRpeKeepTheSameLoad() {
        let rows = [row(100, reps: 5, rpe: 8, done: true), row(nil, reps: 5, rpe: 8)]
        XCTAssertEqual(SetAutofill.afterCompletion(rows, completed: 0, increment: 2.5)[1].load, 100)
    }

    func testHarderThanTargetLowersTheNextSets() {
        let rows = [row(100, reps: 5, rpe: 9.5, done: true), row(nil, reps: 5, rpe: 8), row(nil, reps: 5, rpe: 8, done: true)]
        let out = SetAutofill.afterCompletion(rows, completed: 0, increment: 2.5)
        XCTAssertEqual(out[1].load, 95)
        XCTAssertNil(out[2].load)
    }

    func testEasierThanTargetRaisesTheNextSets() {
        let rows = [row(100, reps: 5, rpe: 6, done: true), row(nil, reps: 5, rpe: 8)]
        XCTAssertEqual(SetAutofill.afterCompletion(rows, completed: 0, increment: 2.5)[1].load, 105)
    }
}
