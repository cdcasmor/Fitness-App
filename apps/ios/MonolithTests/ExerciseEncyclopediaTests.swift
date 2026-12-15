import XCTest
@testable import Monolith

final class ExerciseEncyclopediaTests: XCTestCase {
    func testFiltersCombine() {
        let all = ExerciseCatalog.all
        XCTAssertEqual(ExerciseEncyclopedia.filter(all, equipment: nil, pattern: nil, query: "").count, all.count)
        let db = ExerciseEncyclopedia.filter(all, equipment: .dumbbell, pattern: nil, query: "")
        XCTAssertTrue(!db.isEmpty && db.allSatisfy { $0.equipment == .dumbbell })
        let dbSquat = ExerciseEncyclopedia.filter(all, equipment: .dumbbell, pattern: .squat, query: "")
        XCTAssertTrue(dbSquat.allSatisfy { $0.equipment == .dumbbell && $0.pattern == .squat })
        let bench = ExerciseEncyclopedia.filter(all, equipment: nil, pattern: nil, query: "bench")
        XCTAssertTrue(!bench.isEmpty && bench.allSatisfy { $0.name.lowercased().contains("bench") || $0.pattern.label.lowercased().contains("bench") })
    }

    func testBestsTakeTheTopEstimate() {
        let s1 = LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 100, reps: 5, rpe: 8)
        let s2 = LoggedSet(exerciseId: "bench_bb", setIndex: 1, loadKg: 90, reps: 5, rpe: 8)
        let r = HistoryMetrics.SessionRecord(label: "Upper A", startedAt: .now, endedAt: .now, sets: [s1, s2])
        XCTAssertEqual(ExerciseEncyclopedia.bests([r])["bench_bb"], HistoryMetrics.estimated1RM(loadKg: 100, reps: 5))
    }

    func testNewSlotGoesLastInAccessoryBlock() {
        let slot = ExerciseEncyclopedia.slotForToday(existingOrders: [0, 1, 2], existingBlocks: [1, 1, 2])
        XCTAssertEqual(slot, .init(order: 3, block: 2, sets: 3, repMin: 8, repMax: 12, rpe: 8))
        XCTAssertEqual(ExerciseEncyclopedia.slotForToday(existingOrders: [], existingBlocks: []).order, 0)
    }
}
