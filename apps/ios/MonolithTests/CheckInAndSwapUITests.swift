import Foundation
import Testing
@testable import Monolith

struct CheckInAndSwapUITests {
    @Test func preCheckInMobilityListMatchesStructuredRows() {
        #expect(PreCheckInSheet.mobility.count == 4)
        #expect(PreCheckInSheet.mobilityRows.count == 4)
        #expect(PreCheckInSheet.mobilityRows.first?.name == "Thoracic rotations")
    }

    @Test func postCheckInSkippedReflectsMissingDifficulty() {
        var answers = PostCheckInAnswers()
        #expect(answers.skipped)
        answers.difficulty = .aboutRight
        #expect(!answers.skipped)
    }

    @Test func swapEstimatorProvidesValidAlternativesForBenchPress() throws {
        let bench = try #require(ExerciseCatalog.exercise("bench_bb"))
        let alts = SwapEstimator.alternatives(for: bench, owned: Set(Equipment.allCases))
        #expect(alts.contains { $0.id == "bench_db" })
        #expect(alts.contains { $0.id == "chest_press_m" })
        #expect(alts.contains { $0.id == "pushup" })
    }
}
