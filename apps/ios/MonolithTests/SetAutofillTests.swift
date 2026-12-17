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

    /// Tester case (17 Dec): planned 3–6 reps at RPE 8.5, did 10 reps at RPE 8.5 → next sets 10 reps, same weight.
    func testNextSetsCopyTheRepsAndWeightActuallyDone() {
        let rows = [row(60, reps: 10, rpe: 8.5, done: true), row(60, reps: 3, rpe: 8.5), row(60, reps: 3, rpe: 8.5)]
        let out = SetAutofill.afterCompletion(rows, completed: 0, increment: 2.5)
        XCTAssertEqual(out.dropFirst().map(\.reps), [10, 10])
        XCTAssertEqual(out.dropFirst().map(\.load), [60, 60])
    }

    func testRpeNudgeIsCappedAndTouchedSetsAreKept() {
        let rows = [row(100, reps: 5, rpe: 10, done: true), row(nil, reps: 5, rpe: 6), row(80, reps: 8, rpe: 8, touched: true)]
        let out = SetAutofill.afterCompletion(rows, completed: 0, increment: 2.5)
        XCTAssertEqual(out[1].load, 95, "4 points over target is capped at 2 steps")
        XCTAssertEqual(out[2], rows[2])
    }

    func testBodyweightCopiesRepsOnly() {
        let rows = [row(nil, reps: 12, rpe: 8, done: true), row(nil, reps: 8, rpe: 8)]
        let out = SetAutofill.afterCompletion(rows, completed: 0, increment: 0)
        XCTAssertEqual(out[1].reps, 12)
        XCTAssertNil(out[1].load)
    }
}
