import XCTest
@testable import Monolith

final class RpeSanityCheckTests: XCTestCase {
    private func row(_ load: Double?, reps: Int, rpe: Double, done: Bool = true) -> SetAutofill.Row {
        .init(load: load, reps: reps, rpe: rpe, done: done, touched: true)
    }

    func testPlausibleSetToSetProgressionDoesNotWarn() {
        // Set 1: 60 kg x 10 @ 8.0 (e1RM 84), Set 2: 60 kg x 10 @ 8.5 (e1RM 83) -> -1.2%
        let rows = [row(60, reps: 10, rpe: 8.0), row(60, reps: 10, rpe: 8.5)]
        XCTAssertNil(RpeSanityCheck.evaluate(rows: rows, completed: 1))
    }

    func testImplausibleWeightJumpWithSameRpeWarns() {
        // Dec 21 screenshot case: Set 1: 60 kg x 12 @ 8.5 (e1RM 87), Set 2: 80 kg x 5 @ 8.5 (e1RM 97.3, +12%)
        let rows = [row(60, reps: 12, rpe: 8.5), row(80, reps: 5, rpe: 8.5)]
        let warning = RpeSanityCheck.evaluate(rows: rows, completed: 1)
        XCTAssertNotNil(warning)
        XCTAssertTrue(warning?.contains("+12%") == true)
        XCTAssertTrue(warning?.contains("Set 1") == true)
    }

    func testLargeWeightJumpWithSmallRepDropWarns() {
        // Set 1: 60 kg x 12 @ 8.5 (e1RM 87), Set 2: 80 kg x 10 @ 8.5 (e1RM 110.7, +27%)
        let rows = [row(60, reps: 12, rpe: 8.5), row(80, reps: 10, rpe: 8.5)]
        let warning = RpeSanityCheck.evaluate(rows: rows, completed: 1)
        XCTAssertNotNil(warning)
        XCTAssertTrue(warning?.contains("+27%") == true)
    }

    func testSharpImplausibleDropWarns() {
        // Set 1: 100 kg x 8 @ 8.0 (e1RM 133.3), Set 2: 70 kg x 5 @ 9.0 (e1RM 84, -37%)
        let rows = [row(100, reps: 8, rpe: 8.0), row(70, reps: 5, rpe: 9.0)]
        let warning = RpeSanityCheck.evaluate(rows: rows, completed: 1)
        XCTAssertNotNil(warning)
        XCTAssertTrue(warning?.contains("drop") == true)
    }

    func testInterSessionJumpOverFifteenPercentWarns() {
        // Last session best e1RM: 85 kg; today Set 1: 80 kg x 8 @ 8.5 (e1RM 105.3, +24%)
        let rows = [row(80, reps: 8, rpe: 8.5)]
        let warning = RpeSanityCheck.evaluate(rows: rows, completed: 0, previousSessionE1rm: 85)
        XCTAssertNotNil(warning)
        XCTAssertTrue(warning?.contains("last session") == true)
    }

    func testPlausibleInterSessionPrDoesNotWarn() {
        // Last session best e1RM: 100 kg; today Set 1: 82.5 kg x 6 @ 8.5 (e1RM 103.1, +3%)
        let rows = [row(82.5, reps: 6, rpe: 8.5)]
        XCTAssertNil(RpeSanityCheck.evaluate(rows: rows, completed: 0, previousSessionE1rm: 100))
    }

    func testBodyweightAndZeroRpeDoNotWarn() {
        let bw = [row(nil, reps: 12, rpe: 8.5), row(nil, reps: 15, rpe: 8.5)]
        XCTAssertNil(RpeSanityCheck.evaluate(rows: bw, completed: 1))
        let zeroRpe = [row(60, reps: 12, rpe: 8.5), row(80, reps: 10, rpe: 0)]
        XCTAssertNil(RpeSanityCheck.evaluate(rows: zeroRpe, completed: 1))
    }

    func testBaselinePlannedExerciseUsesMidpointRepsTarget() {
        let benchHyp = PlannedExercise(weekNumber: 1, sessionIndex: 0, order: 0, block: 1,
                                       exerciseId: "bench_bb", sets: 3, repMin: 6, repMax: 10, rpeTarget: 8.5)
        let benchHyb = PlannedExercise(weekNumber: 1, sessionIndex: 0, order: 0, block: 1,
                                       exerciseId: "bench_bb", sets: 3, repMin: 3, repMax: 6, rpeTarget: 8.5)
        XCTAssertEqual(benchHyp.repsTarget, 8)
        XCTAssertEqual(benchHyb.repsTarget, 5)
    }
}
