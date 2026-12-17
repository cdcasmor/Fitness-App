import XCTest
@testable import Monolith

/// Tester bug (17 Dec): deleting a set made the summary say every set was done.
@MainActor
final class DeletedSetSummaryTests: XCTestCase {
    private func model() -> ActiveSessionModel {
        let p = PlannedExercise(sessionIndex: 0, order: 0, block: 1, exerciseId: "squat_bb", sets: 3, repMin: 5, repMax: 8, rpeTarget: 8)
        return ActiveSessionModel(label: "Test", planned: [p], soreness: .none, mobility: false)
    }

    func testDeletedSetCountsAsNotDone() {
        let m = model()
        m.exercises[0].sets.remove(at: 2)
        m.exercises[0].sets[0].done = true
        m.exercises[0].sets[1].done = true
        XCTAssertEqual(m.totalSets, 3)
        let report = PlanComparison.report(for: m)
        XCTAssertEqual(report.plannedSets, 3)
        XCTAssertEqual(report.missedSets, 1)
        XCTAssertNotEqual(report.verdict, "On plan")
    }

    func testAddedSetsStillCountAsExtra() {
        let m = model()
        m.addSet(at: 0)
        m.exercises[0].sets.indices.forEach { m.exercises[0].sets[$0].done = true }
        XCTAssertEqual(m.totalSets, 4)
        XCTAssertEqual(PlanComparison.report(for: m).extraSets, 1)
    }

    func testTargetSurvivesRestoreAndOldSavesFallBack() {
        let m = model()
        m.exercises[0].sets.remove(at: 2)
        let planned = m.exercises.map(\.planned)
        var snap = m.makeSnapshot(accumulatedRestSeconds: 0, restEnds: nil, expandedExerciseId: nil)
        XCTAssertEqual(ActiveSessionModel.restore(from: snap, planned: planned)?.totalSets, 3)
        snap.exercises[0].targetSets = nil // a save from before this change
        XCTAssertEqual(ActiveSessionModel.restore(from: snap, planned: planned)?.totalSets, 2)
    }
}
