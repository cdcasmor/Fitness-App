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

    @Test func requiresSignedInTokenAndAttachesBearerHeader() async {
        let client = AiRefineClient(tokenProvider: { nil })
        let req = AiRefineClient.Request(text: "Too much volume", slots: [], ownedEquipment: ["barbell"], recentAvgRpe: nil)
        do {
            _ = try await client.refine(request: req)
            Issue.record("Expected AiAuthError.signedOut when signed out")
        } catch let error as AiAuthError {
            #expect(error == .signedOut)
            #expect(error.localizedDescription == "Sign in to use AI features")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        let urlReq = try? AiAuthToken.authorizedRequest(
            url: URL(string: "https://example.com/v1/ai/refine")!,
            tokenProvider: { "test-jwt-token" }
        )
        #expect(urlReq?.value(forHTTPHeaderField: "Authorization") == "Bearer test-jwt-token")
    }
}
