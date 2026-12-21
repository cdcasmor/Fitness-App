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

    func testFatigueDriftWithinHalfRpeKeepsLoadUnchanged() {
        let rows = [row(100, reps: 5, rpe: 8.5, done: true), row(100, reps: 5, rpe: 8.0)]
        let outcome = SetAutofill.afterCompletionWithNote(rows, completed: 0, increment: 2.5)
        XCTAssertEqual(outcome.rows[1].load, 100)
        XCTAssertNil(outcome.note)
    }

    func testHarderThanTargetLowersTheNextSets() {
        let rows = [row(100, reps: 5, rpe: 9.5, done: true), row(nil, reps: 5, rpe: 8), row(nil, reps: 5, rpe: 8, done: true)]
        let outcome = SetAutofill.afterCompletionWithNote(rows, completed: 0, increment: 2.5)
        XCTAssertEqual(outcome.rows[1].load, 95)
        XCTAssertNil(outcome.rows[2].load)
        XCTAssertNotNil(outcome.note)
    }

    func testEasierThanTargetRaisesTheNextSets() {
        let rows = [row(100, reps: 5, rpe: 6, done: true), row(nil, reps: 5, rpe: 8)]
        XCTAssertEqual(SetAutofill.afterCompletion(rows, completed: 0, increment: 2.5)[1].load, 105)
    }

    /// M1 spec: Strength lift (3–6 reps @ 8.5) beating target with 50 × 10 @ 8.5 returns to 5 reps with e1RM-raised load.
    func testStrengthBlockBeatingTargetRepsReturnsToRangeWithRaisedLoad() {
        let rx = SetAutofill.Prescription(repMin: 3, repMax: 6, repsTarget: 3, rpeTarget: 8.5)
        let rows = [row(50, reps: 10, rpe: 8.5, done: true), row(50, reps: 3, rpe: 8.5), row(50, reps: 3, rpe: 8.5)]
        let outcome = SetAutofill.afterCompletionWithNote(rows, completed: 0, increment: 2.5, prescription: rx)
        XCTAssertEqual(outcome.rows[1].reps, 5)
        XCTAssertEqual(outcome.rows[1].load, 57.5)
        XCTAssertEqual(outcome.rows[2].reps, 5)
        XCTAssertEqual(outcome.rows[2].load, 57.5)
        XCTAssertTrue(outcome.note?.contains("57.5 kg × 5") == true)
    }

    /// M1 spec: Accessory (8–12 reps) beating target keeps actual reps (double progression).
    func testAccessoryBeatingTargetRepsKeepsActualReps() {
        let rx = SetAutofill.Prescription(repMin: 8, repMax: 12, repsTarget: 10, rpeTarget: 8.5)
        let rows = [row(20, reps: 14, rpe: 8.5, done: true), row(20, reps: 10, rpe: 8.5)]
        let outcome = SetAutofill.afterCompletionWithNote(rows, completed: 0, increment: 2.0, prescription: rx)
        XCTAssertEqual(outcome.rows[1].reps, 14)
        XCTAssertEqual(outcome.rows[1].load, 20)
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

    func testZeroIncrementAndEmptyRpeEdgeCases() {
        // Plate increment 0 uses ~3%/RPE fallback.
        let rowsZeroInc = [row(100, reps: 8, rpe: 10, done: true), row(100, reps: 8, rpe: 8)]
        let outZeroInc = SetAutofill.afterCompletion(rowsZeroInc, completed: 0, increment: 0)
        XCTAssertEqual(outZeroInc[1].load, 94)

        // Empty / 0 RPE falls back to target RPE (no load nudge).
        let rowsEmptyRpe = [row(80, reps: 8, rpe: 0, done: true), row(80, reps: 8, rpe: 8)]
        let outEmptyRpe = SetAutofill.afterCompletion(rowsEmptyRpe, completed: 0, increment: 2.5)
        XCTAssertEqual(outEmptyRpe[1].load, 80)
    }

    /// M1 path parity: Watch / Live Activity `completeNextSet` triggers identical autofill as UI tap/swipe.
    @MainActor
    func testWatchAndLiveActivityCompletionRunsAutofill() {
        let planned = PlannedExercise(
            weekNumber: 1, sessionIndex: 0, order: 0, block: 1,
            exerciseId: "barbell_bench_press", sets: 3, repMin: 3, repMax: 6, rpeTarget: 8.5
        )
        planned.loadKg = 50
        let model = ActiveSessionModel(label: "UPPER A", planned: [planned], soreness: .none, mobility: false)
        model.exercises[0].sets[0].reps = "10"
        model.exercises[0].sets[0].touched = true

        _ = WatchSessionBridge.completeNextSet(in: model, expandedExerciseId: model.exercises[0].id)

        XCTAssertTrue(model.exercises[0].sets[0].done)
        XCTAssertEqual(model.exercises[0].sets[1].reps, "5")
        XCTAssertEqual(model.exercises[0].sets[1].load, "57.5")
        XCTAssertNotNil(model.exercises[0].autofillNote)
    }

    /// Snapshot restore preserves `touched` flags so restored user edits are never overwritten.
    func testSnapshotRestorePreservesTouchedFlag() {
        let planned = PlannedExercise(
            weekNumber: 1, sessionIndex: 0, order: 0, block: 1,
            exerciseId: "barbell_bench_press", sets: 2, repMin: 3, repMax: 6, rpeTarget: 8.0
        )
        planned.repsTarget = 5
        planned.loadKg = 60
        let model = ActiveSessionModel(label: "UPPER A", planned: [planned], soreness: .none, mobility: false)
        model.exercises[0].sets[1].load = "70"
        model.exercises[0].sets[1].touched = true

        let snap = model.makeSnapshot(accumulatedRestSeconds: 0, restEnds: nil, expandedExerciseId: model.exercises[0].id)
        let restored = ActiveSessionModel.restore(from: snap, planned: [planned])

        XCTAssertEqual(restored?.exercises[0].sets[1].touched, true)
        XCTAssertEqual(restored?.exercises[0].sets[1].load, "70")
    }

    func testSmallRpeMissesKeepTheLoad() {
        // docs/25 §3: only misses of a full RPE point or more move the weight.
        for rpe in [7.5, 8.75, 7.25] {
            let rows = [row(100, reps: 5, rpe: rpe, done: true), row(nil, reps: 5, rpe: 8)]
            XCTAssertEqual(SetAutofill.afterCompletion(rows, completed: 0, increment: 2.5)[1].load, 100, "RPE \(rpe)")
        }
        let easier = [row(100, reps: 5, rpe: 7, done: true), row(nil, reps: 5, rpe: 8)]
        XCTAssertEqual(SetAutofill.afterCompletion(easier, completed: 0, increment: 2.5)[1].load, 102.5)
    }
}
