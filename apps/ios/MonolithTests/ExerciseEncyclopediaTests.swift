import SwiftData
import XCTest
@testable import Monolith

final class ExerciseEncyclopediaTests: XCTestCase {
    func testShowsEveryExerciseAndSearchesByNamePatternAndEquipment() {
        let all = ExerciseCatalog.all
        let unfiltered = ExerciseEncyclopedia.filter(all, equipment: nil, pattern: nil, query: "")
        XCTAssertEqual(unfiltered.count, all.count)
        XCTAssertEqual(unfiltered.map(\.name), unfiltered.map(\.name).sorted())
        XCTAssertEqual(ExerciseEncyclopedia.filter(all, equipment: nil, pattern: nil, query: "   ").count, all.count)

        let byName = ExerciseEncyclopedia.filter(all, equipment: nil, pattern: nil, query: "bench")
        XCTAssertTrue(byName.contains { $0.id == "bench_bb" })
        XCTAssertTrue(byName.contains { $0.id == "bench_db" })

        let byPattern = ExerciseEncyclopedia.filter(all, equipment: nil, pattern: nil, query: "single leg")
        XCTAssertTrue(!byPattern.isEmpty && byPattern.allSatisfy { $0.pattern == .lunge })

        let byEquipment = ExerciseEncyclopedia.filter(all, equipment: nil, pattern: nil, query: "bodyweight")
        XCTAssertTrue(!byEquipment.isEmpty && byEquipment.allSatisfy { $0.equipment == .bodyweight })
    }

    func testFiltersCombineEquipmentPatternAndQuery() {
        let all = ExerciseCatalog.all
        for eq in Equipment.allCases {
            let filtered = ExerciseEncyclopedia.filter(all, equipment: eq, pattern: nil, query: "")
            XCTAssertFalse(filtered.isEmpty, "Expected exercises for \(eq.rawValue)")
            XCTAssertTrue(filtered.allSatisfy { $0.equipment == eq })
        }

        let dbSquat = ExerciseEncyclopedia.filter(all, equipment: .dumbbell, pattern: .squat, query: "")
        XCTAssertEqual(dbSquat.map(\.id), ["goblet_db"])

        let combined = ExerciseEncyclopedia.filter(all, equipment: .barbell, pattern: .hinge, query: "romanian")
        XCTAssertEqual(combined.map(\.id), ["rdl_bb"])
    }

    func testBestsTakeTheTopEstimateAcrossSessions() {
        let s1 = LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 100, reps: 5, rpe: 8)
        let s2 = LoggedSet(exerciseId: "bench_bb", setIndex: 1, loadKg: 90, reps: 5, rpe: 8)
        let bw = LoggedSet(exerciseId: "pushup", setIndex: 0, loadKg: 0, reps: 15, rpe: 8)
        let r = HistoryMetrics.SessionRecord(label: "Upper A", startedAt: .now, endedAt: .now, sets: [s1, s2, bw])
        let bests = ExerciseEncyclopedia.bests([r])
        XCTAssertEqual(bests["bench_bb"], HistoryMetrics.estimated1RM(loadKg: 100, reps: 5))
        XCTAssertEqual(bests["pushup"], 0)
        XCTAssertNil(bests["squat_bb"])
    }

    func testNewSlotAlwaysUsesBlock2EvenWhenBlock3Exists() {
        let slot = ExerciseEncyclopedia.slotForToday(
            existingOrders: [0, 1, 2, 3, 4, 5, 6],
            existingBlocks: [1, 1, 2, 2, 2, 3, 3]
        )
        XCTAssertEqual(slot, .init(order: 7, block: 2, sets: 3, repMin: 8, repMax: 12, rpe: 8))

        let emptySlot = ExerciseEncyclopedia.slotForToday(existingOrders: [], existingBlocks: [])
        XCTAssertEqual(emptySlot, .init(order: 0, block: 2, sets: 3, repMin: 8, repMax: 12, rpe: 8))
    }

    func testEveryCatalogExerciseHasCues() {
        for exercise in ExerciseCatalog.all {
            let cue = ExerciseCues.cue(exercise.id)
            XCTAssertNotNil(cue, "Missing cue for \(exercise.id)")
            XCTAssertFalse(cue?.setup.isEmpty ?? true)
            XCTAssertFalse(cue?.cues.isEmpty ?? true)
            XCTAssertFalse(cue?.mistake.isEmpty ?? true)
        }
    }

    @MainActor
    func testAddToTodayAppendsBlock2SlotAndPreventsDuplicates() throws {
        let container = try ModelContainer(
            for: Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self, PlannedExercise.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let profile = Profile(
            experience: .intermediate, daysPerWeek: 4, timezoneId: "UTC",
            units: .metric, equipment: Equipment.allCases
        )
        context.insert(profile)
        ProgramStore.ensureSixWeekProgram(in: context, profile: profile)

        let before = ExerciseEncyclopedia.todayPlanned(for: profile, in: context)
        XCTAssertEqual(before.count, ProgramTemplate.sessions[0].slots.count)
        XCTAssertTrue(before.contains { $0.exerciseId == "bench_bb" })
        XCTAssertFalse(before.contains { $0.exerciseId == "goblet_db" })

        // Already in today's workout -> rejected.
        XCTAssertFalse(ExerciseEncyclopedia.addToToday(exerciseId: "bench_bb", profile: profile, in: context))

        // New exercise -> appended in block 2, 3 x 8-12 @ RPE 8, linked to today's ProgramDay.
        XCTAssertTrue(ExerciseEncyclopedia.addToToday(exerciseId: "goblet_db", profile: profile, in: context))
        let after = ExerciseEncyclopedia.todayPlanned(for: profile, in: context)
        XCTAssertEqual(after.count, before.count + 1)

        let added = try XCTUnwrap(after.first { $0.exerciseId == "goblet_db" })
        XCTAssertEqual(added.weekNumber, profile.week)
        XCTAssertEqual(added.sessionIndex, 0)
        XCTAssertEqual(added.block, 2)
        XCTAssertEqual(added.sets, 3)
        XCTAssertEqual(added.repMin, 8)
        XCTAssertEqual(added.repMax, 12)
        XCTAssertEqual(added.rpeTarget, 8)
        XCTAssertEqual(added.order, (before.map(\.order).max() ?? -1) + 1)
        XCTAssertNotNil(added.day)
        XCTAssertTrue(added.day?.exercises.contains { $0.exerciseId == "goblet_db" } ?? false)

        // Adding the same exercise again -> rejected (no duplicate).
        XCTAssertFalse(ExerciseEncyclopedia.addToToday(exerciseId: "goblet_db", profile: profile, in: context))
        XCTAssertEqual(ExerciseEncyclopedia.todayPlanned(for: profile, in: context).count, before.count + 1)
    }
}
