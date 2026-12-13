import DesignSystem
import Foundation
import Testing
@testable import Monolith

struct LiveActivityAndWidgetTests {
    @Test func snapshotRoundTripsThroughUserDefaultsStore() throws {
        let suite = "monolith.tests.widget.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let snapshot = TodayWorkoutSnapshot(
            sessionLabel: "LOWER A",
            goalLabel: "Strength",
            week: 3,
            exerciseCount: 4,
            completedThisWeek: 2,
            daysPerWeek: 4,
            readinessPercent: 84
        )
        WidgetSnapshotStore.save(snapshot, defaults: defaults)
        let loaded = WidgetSnapshotStore.load(defaults: defaults)
        #expect(loaded == snapshot)
    }

    @Test func snapshotStoreFallsBackToPlaceholderWhenEmpty() throws {
        let suite = "monolith.tests.empty.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(WidgetSnapshotStore.load(defaults: defaults) == .placeholder)
    }

    #if canImport(ActivityKit) && os(iOS)
    @MainActor
    @Test func liveActivityStateTracksCurrentExerciseSetsAndRestTimer() {
        let planned = ProgramTemplate.build(owned: Set(Equipment.allCases)).filter { $0.sessionIndex == 0 }
        let model = ActiveSessionModel(label: "UPPER A", planned: planned, soreness: .none, mobility: false)
        model.exercises[0].sets[0].load = "82.5"
        model.exercises[0].sets[0].done = true
        let restEnd = Date().addingTimeInterval(120)

        let state = WorkoutLiveActivityManager.makeState(
            from: model,
            expandedExerciseId: model.exercises[0].id,
            restEnds: restEnd
        )
        #expect(state.exerciseName == "Barbell Bench Press")
        #expect(state.currentSet == 2)
        #expect(state.totalSets == 3)
        #expect(state.completedSets == 1)
        #expect(state.restEndsAt == restEnd)
        #expect(state.progress > 0 && state.progress < 1)
    }
    #endif
}
