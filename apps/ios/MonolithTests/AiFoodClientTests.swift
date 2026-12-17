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
        // The breakdown is kept with the logged meal, including the user's edit.
        #expect(entry.items.map(\.name) == ["Chicken Breast", "Rice"])
        #expect(entry.items[0].kcal == 400)
        #expect(entry.items[1].grams == 150)
    }

    @Test func scalingAnItemScalesGramsAndMacrosTogether() {
        var draft = AiFoodClient.EditableDraft(from: .init(
            items: [.init(name: "Rice", grams: 200, kcal: 260, protein: 5, carbs: 56, fat: 0.6)],
            kcal: 260, protein: 5, carbs: 56, fat: 0.6, confidence: 0.8, questions: []
        ))
        draft.scale(item: 0, by: 0.75)
        #expect(draft.items[0].grams == 150)
        #expect(draft.items[0].kcal == 195)
        #expect(draft.items[0].carbs == 42)
        draft.scale(item: 5, by: 2) // out of range: no change, no crash
        #expect(draft.items.count == 1)
    }

    @Test func breakdownSurvivesBackupRoundTrip() {
        let entry = FoodEntry(name: "Roast dinner", kcal: 640, proteinG: 48, carbsG: 55, fatG: 24)
        entry.items = [FoodItemLine(name: "Roast chicken", grams: 180, kcal: 300, protein: 42, carbs: 0, fat: 14)]
        let restored = BackupCodec.makeFood(BackupCodec.food(entry))
        #expect(restored.items == entry.items)
        let quickAdd = FoodEntry(name: "Snack", kcal: 200, proteinG: 5, carbsG: 20, fatG: 10)
        #expect(BackupCodec.food(quickAdd).itemsJSON == nil)
        #expect(BackupCodec.makeFood(BackupCodec.food(quickAdd)).items.isEmpty)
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
