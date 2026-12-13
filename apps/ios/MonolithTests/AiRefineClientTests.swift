import Foundation
import Testing
@testable import Monolith

@Suite("AI2 Program Refine Client")
struct AiRefineClientTests {
    @MainActor
    @Test func appliesConfirmedDiffsToMatchingPlannedExercises() {
        let planned = ProgramTemplate.build(owned: Set(Equipment.allCases))
        let target = planned.first { $0.sessionIndex == 0 && $0.order == 0 }!
        target.loadKg = 100
        let diff = AiRefineClient.DiffItem(
            sessionIndex: 0,
            order: 0,
            exerciseId: target.exerciseId,
            newExerciseId: "bench_db",
            setsBefore: target.sets,
            setsAfter: 2,
            loadBeforeKg: 100,
            loadAfterKg: 90,
            summary: "Swap bench_bb -> bench_db (pain-safe)."
        )

        let count = AiRefineClient.apply(diffs: [diff], to: planned)
        #expect(count == 1)
        #expect(target.exerciseId == "bench_db")
        #expect(target.sets == 2)
        #expect(target.loadKg == 90)
        #expect(target.reason.contains("pain-safe"))
    }
}
