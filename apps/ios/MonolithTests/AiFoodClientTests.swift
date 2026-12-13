import Foundation
import Testing
@testable import Monolith

@Suite("AI3 Food AI Client & Editable Draft")
struct AiFoodClientTests {
    @Test func editableDraftRecomputesTotalsAndOnlyProducesEntryOnConfirm() {
        let response = AiFoodClient.AnalysisResponse(
            items: [
                .init(name: "Chicken Breast", grams: 200, kcal: 330, protein: 62, carbs: 0, fat: 7),
                .init(name: "Rice", grams: 150, kcal: 195, protein: 4, carbs: 42, fat: 0.5)
            ],
            kcal: 525,
            protein: 66,
            carbs: 42,
            fat: 7.5,
            confidence: 0.87,
            questions: ["Any oil?"]
        )

        var draft = AiFoodClient.EditableDraft(from: response)
        #expect(draft.totalKcal == 525)
        #expect(draft.totalProtein == 66)

        // User edits first item before confirming.
        draft.items[0].kcal = 400
        draft.items[0].protein = 75
        draft.title = "Chicken & Rice Bowl"

        let entry = draft.makeConfirmedEntry()
        #expect(entry.name == "Chicken & Rice Bowl")
        #expect(entry.kcal == 595)
        #expect(entry.proteinG == 79)
        #expect(entry.carbsG == 42)
        #expect(entry.fatG == 7.5)
    }

    @Test func requiresSignedInTokenAndAttachesBearerHeader() async {
        let signedOut = AiFoodClient(tokenProvider: { nil })
        do {
            _ = try await signedOut.analyze(text: "200g chicken")
            Issue.record("Expected AiAuthError.signedOut when signed out")
        } catch let error as AiAuthError {
            #expect(error == .signedOut)
            #expect(error.localizedDescription == "Sign in to use AI features")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        let urlReq = try? AiAuthToken.authorizedRequest(
            url: URL(string: "https://example.com/v1/ai/food")!,
            tokenProvider: { "test-jwt-token" }
        )
        #expect(urlReq?.value(forHTTPHeaderField: "Authorization") == "Bearer test-jwt-token")
    }
}
