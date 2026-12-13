import Foundation
import Testing
@testable import Monolith

@Suite("W1 WatchConnectivity Workout State & Complete Set")
struct WatchWorkoutStateTests {
    @Test func workoutStateRoundTripsThroughWatchConnectivityDictionary() {
        let state = WatchWorkoutState(
            workoutLabel: "UPPER A",
            exerciseName: "Barbell Bench Press",
            setNumber: 2,
            totalSets: 3,
            targetSummary: "80 kg × 8 reps",
            restEndsEpoch: 1_765_600_090,
            isActive: true
        )

        let payload = state.dictionaryPayload()
        let decoded = WatchWorkoutState(dictionary: payload)
        #expect(decoded == state)
    }

    @MainActor
    @Test func bridgeBuildsStateAndCompletesNextSetFromWatch() {
        let planned = ProgramTemplate.build(owned: Set(Equipment.allCases)).filter { $0.sessionIndex == 0 }
        let model = ActiveSessionModel(label: "UPPER A", planned: planned, soreness: .none, mobility: false)
        let firstId = model.exercises[0].id

        let before = WatchSessionBridge.makeState(from: model, expandedExerciseId: firstId, restEnds: nil)
        #expect(before.workoutLabel == "UPPER A")
        #expect(before.setNumber == 1)
        #expect(before.totalSets == model.exercises[0].sets.count)
        #expect(before.isActive)

        let block = WatchSessionBridge.completeNextSet(in: model, expandedExerciseId: firstId)
        #expect(block == model.exercises[0].planned.block)
        #expect(model.exercises[0].sets[0].done)

        let after = WatchSessionBridge.makeState(from: model, expandedExerciseId: firstId, restEnds: nil)
        #expect(after.setNumber == min(after.totalSets, 2))
    }
}
