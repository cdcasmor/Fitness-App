import XCTest
@testable import Monolith

final class LiveActivityFormattingTests: XCTestCase {
    func testWeightedExerciseWithLoadShowsUnitAndReps() {
        XCTAssertEqual(
            WorkoutLiveActivityManager.targetSummary(loadText: "60", repsText: "8", equipment: .dumbbell, units: .metric),
            "60 kg × 8"
        )
        XCTAssertEqual(
            WorkoutLiveActivityManager.targetSummary(loadText: "135", repsText: "8", equipment: .barbell, units: .imperial),
            "135 lb × 8"
        )
    }

    func testWeightedExerciseWithEmptyOrZeroLoadNeverRendersBodyweight() {
        let empty = WorkoutLiveActivityManager.targetSummary(loadText: "", repsText: "10", equipment: .dumbbell, units: .metric)
        let zero = WorkoutLiveActivityManager.targetSummary(loadText: "0", repsText: "10", equipment: .machine, units: .imperial)
        XCTAssertEqual(empty, "— kg × 10")
        XCTAssertEqual(zero, "— lb × 10")
        XCTAssertFalse(empty.lowercased().contains("bodyweight"))
        XCTAssertFalse(zero.lowercased().contains("bodyweight"))
    }

    func testBodyweightExerciseRendersBodyweightWhenUnloadedAndWeightWhenLoaded() {
        XCTAssertEqual(
            WorkoutLiveActivityManager.targetSummary(loadText: "", repsText: "12", equipment: .bodyweight, units: .metric),
            "Bodyweight × 12"
        )
        XCTAssertEqual(
            WorkoutLiveActivityManager.targetSummary(loadText: "10", repsText: "10", equipment: .bodyweight, units: .metric),
            "10 kg × 10"
        )
    }
}
