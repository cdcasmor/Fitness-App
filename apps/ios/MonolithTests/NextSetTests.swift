import XCTest
@testable import Monolith

/// Tester bug (17 Dec): the rest alert named the exercise just finished instead of the next one.
final class NextSetTests: XCTestCase {
    private func model() -> ActiveSessionModel {
        let planned = ["squat_bb", "deadlift_bb", "pullup"].enumerated().map { i, id in
            PlannedExercise(sessionIndex: 0, order: i, block: 1, exerciseId: id, sets: 2, repMin: 5, repMax: 8, rpeTarget: 8)
        }
        return ActiveSessionModel(label: "Test", planned: planned, soreness: .none, mobility: false)
    }

    func testMidExerciseNamesTheSameExerciseNextSet() {
        let m = model()
        m.exercises[0].sets[0].done = true
        XCTAssertEqual(m.nextSetText(after: m.exercises[0].id), "\(ExerciseCatalog.exercise("squat_bb")!.name) · set 2 of 2")
    }

    func testAfterTheLastSetNamesTheNextExercise() {
        let m = model()
        m.exercises[0].sets.indices.forEach { m.exercises[0].sets[$0].done = true }
        let text = m.nextSetText(after: m.exercises[0].id)
        XCTAssertTrue(text.hasPrefix(ExerciseCatalog.exercise("deadlift_bb")!.name), text)
        XCTAssertTrue(text.hasSuffix("set 1 of 2"), text)
    }

    func testSkippedExercisesAreJumpedAndDoneMeansEmpty() {
        let m = model()
        m.exercises[0].sets.indices.forEach { m.exercises[0].sets[$0].done = true }
        m.exercises[1].skipped = true
        XCTAssertTrue(m.nextSetText(after: m.exercises[0].id).hasPrefix(ExerciseCatalog.exercise("pullup")!.name))
        m.exercises[2].sets.indices.forEach { m.exercises[2].sets[$0].done = true }
        XCTAssertEqual(m.nextSetText(after: nil), "")
    }

    func testDoNextOrderIsFollowed() {
        let m = model()
        m.moveToNext(2, after: m.exercises[0].id)
        m.exercises[0].sets.indices.forEach { m.exercises[0].sets[$0].done = true }
        XCTAssertTrue(m.nextSetText(after: m.exercises[0].id).hasPrefix(ExerciseCatalog.exercise("pullup")!.name))
    }
}
