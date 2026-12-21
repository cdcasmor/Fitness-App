import XCTest
@testable import Monolith

/// Tester feedback: after squats, let the lifter go straight to deadlifts instead of pull-ups.
final class SessionOrderTests: XCTestCase {
    private func model(_ ids: [(String, Int)]) -> ActiveSessionModel {
        let planned = ids.enumerated().map { i, item in
            PlannedExercise(sessionIndex: 0, order: i, block: item.1, exerciseId: item.0,
                            sets: 2, repMin: 5, repMax: 8, rpeTarget: 8)
        }
        return ActiveSessionModel(label: "Test", planned: planned, soreness: .none, mobility: false)
    }

    func testDoNextMovesExerciseRightAfterCurrent() {
        let m = model([("squat_bb", 1), ("pullup", 1), ("deadlift_bb", 1), ("bench_db", 2)])
        let current = m.exercises[0].id
        XCTAssertTrue(m.canMoveToNext(2, after: current))
        m.moveToNext(2, after: current)
        XCTAssertEqual(m.exercises.map(\.exerciseId), ["squat_bb", "deadlift_bb", "pullup", "bench_db"])
        XCTAssertEqual(m.blockRuns.map(\.block), [1, 2])
    }

    func testDoNextIsHiddenWhenItWouldChangeNothingOrTheExerciseStarted() {
        let m = model([("squat_bb", 1), ("pullup", 1), ("deadlift_bb", 1)])
        let current = m.exercises[0].id
        XCTAssertFalse(m.canMoveToNext(0, after: current), "current exercise")
        XCTAssertFalse(m.canMoveToNext(1, after: current), "already next")
        m.exercises[2].sets[0].done = true
        XCTAssertFalse(m.canMoveToNext(2, after: current), "already started")
        m.exercises[1].skipped = true
        XCTAssertFalse(m.canMoveToNext(1, after: current), "skipped")
    }

    func testSkippedImmediateNextMakesFollowingExerciseNextActive() {
        let m = model([("incline_db", 2), ("pulldown", 2), ("lateral_db", 2), ("curl_db", 3)])
        let current = m.exercises[0].id
        m.exercises[1].skipped = true
        XCTAssertFalse(m.canMoveToNext(1, after: current))
        XCTAssertFalse(m.canMoveToNext(2, after: current), "Lateral Raise is now already next active")
        XCTAssertTrue(m.canMoveToNext(3, after: current))
    }

    func testMovingAcrossBlocksSplitsTheBlockHeaders() {
        let m = model([("squat_bb", 1), ("pullup", 1), ("bench_db", 2)])
        m.moveToNext(2, after: m.exercises[0].id)
        XCTAssertEqual(m.exercises.map(\.exerciseId), ["squat_bb", "bench_db", "pullup"])
        XCTAssertEqual(m.blockRuns.map(\.block), [1, 2, 1])
        XCTAssertEqual(m.blockRuns.flatMap(\.indices), [0, 1, 2])
    }

    func testNewOrderSurvivesASnapshotRestore() {
        let m = model([("squat_bb", 1), ("pullup", 1), ("deadlift_bb", 1)])
        let planned = m.exercises.map(\.planned)
        m.moveToNext(2, after: m.exercises[0].id)
        let snap = m.makeSnapshot(accumulatedRestSeconds: 0, restEnds: nil, expandedExerciseId: m.exercises[0].id)
        let restored = ActiveSessionModel.restore(from: snap, planned: planned)
        XCTAssertEqual(restored?.exercises.map(\.exerciseId), ["squat_bb", "deadlift_bb", "pullup"])
    }
}
