import XCTest
@testable import Monolith

final class WeightAdjustmentTests: XCTestCase {
    private func row(
        _ load: Double?,
        reps: Int = 10,
        rpe: Double = 8.5,
        done: Bool = false,
        touched: Bool = false,
        repsTouched: Bool = false
    ) -> SetAutofill.Row {
        .init(load: load, reps: reps, rpe: rpe, done: done, touched: touched, repsTouched: repsTouched)
    }

    func testDroppingWeightOnAccessoryIncreasesSuggestedRepsToHoldRpe() {
        // Set 1 done: 60 kg x 10 @ 8.5 (e1RM 83 kg). User drops Set 2 weight by 5 kg to 55 kg.
        // At 55 kg @ 8.5 (RIR 1.5): reps = 30 * (83/55 - 1) - 1.5 = 13.77 -> 14 reps.
        let rx = SetAutofill.Prescription(repMin: 8, repMax: 12, repsTarget: 10, rpeTarget: 8.5)
        let rows = [
            row(60, reps: 10, rpe: 8.5, done: true, touched: true),
            row(55, reps: 10, rpe: 8.5, done: false, touched: true, repsTouched: false),
            row(60, reps: 10, rpe: 8.5, done: false, touched: false, repsTouched: false)
        ]
        let out = SetAutofill.adjustForWeightEdit(rows, edited: 1, prescription: rx)
        XCTAssertEqual(out[1].reps, 14)
        XCTAssertEqual(out[2].load, 55)
        XCTAssertEqual(out[2].reps, 14)
    }

    func testDroppingWeightBy10LbsInImperialIncreasesSuggestedReps() {
        // Set 1 done: 100 lb x 10 @ 8.5 (e1RM 138.3 lb). User drops Set 2 to 90 lb.
        // At 90 lb @ 8.5: reps = 30 * (138.33/90 - 1) - 1.5 = 14.6 -> 15 reps.
        let rx = SetAutofill.Prescription(repMin: 8, repMax: 12, repsTarget: 10, rpeTarget: 8.5)
        let rows = [
            row(100, reps: 10, rpe: 8.5, done: true, touched: true),
            row(90, reps: 10, rpe: 8.5, done: false, touched: true, repsTouched: false)
        ]
        let out = SetAutofill.adjustForWeightEdit(rows, edited: 1, prescription: rx)
        XCTAssertGreaterThan(out[1].reps, 10)
        XCTAssertLessThanOrEqual(out[1].reps, 18)
    }

    func testManuallyEditedRepsAreNeverOverwrittenByWeightChange() {
        let rx = SetAutofill.Prescription(repMin: 8, repMax: 12, repsTarget: 10, rpeTarget: 8.5)
        let rows = [
            row(60, reps: 10, rpe: 8.5, done: true, touched: true),
            row(55, reps: 9, rpe: 8.5, done: false, touched: true, repsTouched: true),
            row(60, reps: 10, rpe: 8.5, done: false, touched: false, repsTouched: false)
        ]
        let out = SetAutofill.adjustForWeightEdit(rows, edited: 1, prescription: rx)
        XCTAssertEqual(out[1].reps, 9, "Explicitly edited reps must stay 9")
        XCTAssertEqual(out[2].reps, 14, "Later untouched row still recalculates")
    }

    func testRaisingWeightLowersSuggestedRepsWithinBounds() {
        let rx = SetAutofill.Prescription(repMin: 8, repMax: 12, repsTarget: 10, rpeTarget: 8.5)
        let rows = [
            row(60, reps: 10, rpe: 8.5, done: true, touched: true),
            row(70, reps: 10, rpe: 8.5, done: false, touched: true, repsTouched: false)
        ]
        let out = SetAutofill.adjustForWeightEdit(rows, edited: 1, prescription: rx)
        XCTAssertEqual(out[1].reps, 6, "Clamped at repMin - 2 = 6")
    }

    func testWeightDisplayConversionsAndIncrementsAreConsistent() {
        XCTAssertEqual(WeightDisplay.headerLabel(.metric), "KG")
        XCTAssertEqual(WeightDisplay.headerLabel(.imperial), "LB")
        XCTAssertEqual(WeightDisplay.step(incrementKg: 2.5, units: .metric), 2.5)
        XCTAssertEqual(WeightDisplay.step(incrementKg: 2.5, units: .imperial), 5.0)
        XCTAssertEqual(WeightDisplay.step(incrementKg: 5.0, units: .imperial), 10.0)
        XCTAssertEqual(WeightDisplay.fromKg(60, units: .imperial), 132.5)
        XCTAssertEqual(WeightDisplay.toKg(132.5, units: .imperial), 60.1)
    }

    func testActiveSessionModelLogsCanonicalKgInImperialMode() {
        let planned = PlannedExercise(weekNumber: 1, sessionIndex: 0, order: 0, block: 2,
                                      exerciseId: "incline_db", sets: 2, repMin: 8, repMax: 12, rpeTarget: 8.5)
        planned.loadKg = 60
        let model = ActiveSessionModel(label: "UPPER A", planned: [planned], soreness: .none,
                                       mobility: false, units: .imperial)
        XCTAssertEqual(model.exercises[0].sets[0].load, "132.5")
        model.exercises[0].sets[0].done = true
        let logged = model.logged(for: 0)
        XCTAssertEqual(logged.count, 1)
        XCTAssertEqual(logged[0].loadKg, 60.1, accuracy: 0.2)
    }
}
