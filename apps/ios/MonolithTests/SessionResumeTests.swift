import Foundation
import Testing
@testable import Monolith

@Suite("C3 Session Resume & Edge Cases")
struct SessionResumeTests {
    private func makePlanned() -> [PlannedExercise] {
        ProgramTemplate.build(owned: Set(Equipment.allCases)).filter { $0.sessionIndex == 0 }
    }

    @Test func snapshotSurvivesKillAndRestoresExactState() throws {
        let suite = UserDefaults(suiteName: "monolith.test.c3.\(UUID().uuidString)")!
        let store = ActiveSessionStore(defaults: suite)
        let planned = makePlanned()
        let start = Date(timeIntervalSince1970: 1_700_000_000)

        let original = ActiveSessionModel(label: "UPPER A", planned: planned, soreness: .mild,
                                          mobility: true, sessionIndex: 0, startedAt: start)
        original.exercises[0].sets[0].load = "82.5"
        original.exercises[0].sets[0].reps = "6"
        original.exercises[0].sets[0].rpe = 8.5
        original.exercises[0].sets[0].done = true
        original.addSet(at: 0)
        original.toggleSkip(at: 1)

        let snap = original.makeSnapshot(
            accumulatedRestSeconds: 95,
            restEnds: start.addingTimeInterval(180),
            expandedExerciseId: original.exercises[0].id
        )
        store.save(snap)

        let reloaded = try #require(store.load())
        let restored = try #require(ActiveSessionModel.restore(from: reloaded, planned: planned))

        #expect(restored.label == "UPPER A")
        #expect(restored.startedAt == start)
        #expect(restored.soreness == .mild)
        #expect(restored.mobility == true)
        #expect(restored.initialAccumulatedRestSeconds == 95)
        #expect(restored.exercises[0].sets.count == planned[0].sets + 1)
        #expect(restored.exercises[0].sets[0].done == true)
        #expect(restored.exercises[0].sets[0].load == "82.5")
        #expect(restored.exercises[1].skipped == true)
        #expect(restored.completedSets == 1)
    }

    @Test func skipExerciseExcludesSetsFromLoggedAndCount() {
        let planned = makePlanned()
        let model = ActiveSessionModel(label: "UPPER A", planned: planned, soreness: .none, mobility: false)
        model.exercises[0].sets[0].load = "80"
        model.exercises[0].sets[0].reps = "5"
        model.exercises[0].sets[0].done = true
        #expect(model.completedSets == 1)
        #expect(model.logged(for: 0).count == 1)

        model.toggleSkip(at: 0)
        #expect(model.exercises[0].skipped == true)
        #expect(model.completedSets == 0)
        #expect(model.logged(for: 0).isEmpty)

        model.toggleSkip(at: 0)
        #expect(model.completedSets == 1)
        #expect(model.logged(for: 0).count == 1)
    }

    @Test func addSetInheritsLastSetAndStartsUnchecked() {
        let planned = makePlanned()
        let model = ActiveSessionModel(label: "UPPER A", planned: planned, soreness: .none, mobility: false)
        let beforeCount = model.exercises[0].sets.count
        model.exercises[0].sets[beforeCount - 1].load = "90"
        model.exercises[0].sets[beforeCount - 1].reps = "5"
        model.exercises[0].sets[beforeCount - 1].rpe = 9.0
        model.exercises[0].sets[beforeCount - 1].done = true

        model.addSet(at: 0)
        #expect(model.exercises[0].sets.count == beforeCount + 1)
        let added = model.exercises[0].sets.last!
        #expect(added.load == "90")
        #expect(added.reps == "5")
        #expect(added.rpe == 9.0)
        #expect(added.done == false)
    }

    @Test func editCompletedSetPreservesDoneStateAndUpdatesLoggedOutput() {
        let planned = makePlanned()
        let model = ActiveSessionModel(label: "UPPER A", planned: planned, soreness: .none, mobility: false)
        model.exercises[0].sets[0].load = "80"
        model.exercises[0].sets[0].reps = "5"
        model.exercises[0].sets[0].rpe = 8.0
        model.exercises[0].sets[0].done = true

        model.updateSet(exerciseIndex: 0, setIndex: 0, load: "85", reps: "6", rpe: 9.0)
        #expect(model.exercises[0].sets[0].done == true)
        let logged = model.logged(for: 0)
        #expect(logged.count == 1)
        #expect(logged[0].loadKg == 85)
        #expect(logged[0].reps == 6)
        #expect(logged[0].rpe == 9.0)
    }

    @Test func discardClearsPersistedSnapshot() {
        let suite = UserDefaults(suiteName: "monolith.test.c3.discard.\(UUID().uuidString)")!
        let store = ActiveSessionStore(defaults: suite)
        let planned = makePlanned()
        let model = ActiveSessionModel(label: "UPPER A", planned: planned, soreness: .none, mobility: false)
        store.save(model.makeSnapshot(accumulatedRestSeconds: 0, restEnds: nil, expandedExerciseId: nil))
        #expect(store.load() != nil)

        store.clear()
        #expect(store.load() == nil)
    }
}
