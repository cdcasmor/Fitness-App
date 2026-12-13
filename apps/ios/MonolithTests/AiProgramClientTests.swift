import Foundation
import Testing
@testable import Monolith

@Suite("AI1 Program Generation Client")
struct AiProgramClientTests {
    @Test func convertsValidatedProgramResponseAndFiltersUnknownIds() {
        let response = AiProgramClient.ProgramResponse(
            seed: 42,
            split: "Upper / Lower",
            periodization: "linear",
            weeks: 6,
            rationale: "Balanced starter block.",
            sessions: [
                .init(sessionIndex: 0, label: "UPPER A", exercises: [
                    .init(order: 0, block: 1, exerciseId: "bench_bb", sets: 3, repMin: 3, repMax: 6,
                          repsTarget: 3, loadKg: 0, rpeTarget: 8.5, reason: "Start with working weight."),
                    .init(order: 1, block: 2, exerciseId: "not_in_catalog", sets: 3, repMin: 8, repMax: 12,
                          repsTarget: 8, loadKg: 0, rpeTarget: 8.5, reason: "Filtered out.")
                ])
            ]
        )

        let planned = AiProgramClient.buildPlannedExercises(from: response, owned: [.barbell, .dumbbell])
        #expect(planned.count == 1)
        #expect(planned[0].exerciseId == "bench_bb")
        #expect(planned[0].sets == 3)
        #expect(planned[0].rpeTarget == 8.5)
    }

    @Test func fallsBackToLocalTemplateWhenOfflineOrNil() {
        let fallback = AiProgramClient.buildPlannedExercises(from: nil, owned: [.dumbbell])
        #expect(!fallback.isEmpty)
        #expect(fallback.count == ProgramTemplate.build(owned: [.dumbbell]).count)
    }

    @Test func requiresSignedInTokenAndAttachesBearerHeader() async {
        let signedOut = AiProgramClient(tokenProvider: { nil })
        let req = AiProgramClient.Request(
            goal: "hypertrophy", experience: "beginner", daysPerWeek: 3,
            equipment: ["dumbbell"], sessionLengthMin: 45, limitations: nil
        )
        do {
            _ = try await signedOut.generate(request: req)
            Issue.record("Expected AiAuthError.signedOut when no Supabase session exists")
        } catch let error as AiAuthError {
            #expect(error == .signedOut)
            #expect(error.localizedDescription == "Sign in to use AI features")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        let urlReq = try? AiAuthToken.authorizedRequest(
            url: URL(string: "https://example.com/v1/ai/program")!,
            tokenProvider: { "test-jwt-token" }
        )
        #expect(urlReq?.value(forHTTPHeaderField: "Authorization") == "Bearer test-jwt-token")
    }
}
