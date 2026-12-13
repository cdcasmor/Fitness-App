import Foundation
import SwiftData
import Testing
@testable import Monolith

@Suite("N1 Food Database Client, Barcode & Custom Foods")
struct FoodDatabaseTests {
    @Test func decodesNormalizedFoodResponseAndMapsToFoodItem() throws {
        let json = """
        {
          "query": "greek yogurt",
          "provider": "fdc",
          "items": [
            {
              "id": "fdc:170903",
              "source": "fdc",
              "barcode": "0737628064502",
              "name": "Yogurt, Greek, plain, nonfat",
              "brand": "Dairy Co",
              "servingLabel": "100 g",
              "servingGrams": 100,
              "kcalPer100g": 59,
              "proteinPer100g": 10.2,
              "carbsPer100g": 3.6,
              "fatPer100g": 0.4
            }
          ]
        }
        """
        let decoded = try JSONDecoder().decode(FoodDatabaseClient.SearchResponse.self, from: Data(json.utf8))
        #expect(decoded.provider == "fdc")
        #expect(decoded.items.count == 1)

        let item = decoded.items[0].asFoodItem
        #expect(item.id == "fdc:170903")
        #expect(item.name == "Dairy Co — Yogurt, Greek, plain, nonfat")
        #expect(item.kcal == 59)
        #expect(item.proteinG == 10.2)
        #expect(item.category == "USDA")
    }

    @Test func foodDatabaseClientRequiresAuthTokenWhenSignedOut() async {
        let client = FoodDatabaseClient(tokenProvider: { nil })
        do {
            _ = try await client.search(query: "oats")
            Issue.record("Expected AiAuthError.signedOut when signed out")
        } catch let error as AiAuthError {
            #expect(error == .signedOut)
            #expect(error.localizedDescription == "Sign in to use AI features")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @MainActor
    @Test func customFoodPersistsInSwiftDataAndAppearsInSearch() throws {
        let schema = Schema([CustomFood.self])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)

        let custom = CustomFood(
            name: "Homemade Mass Shake",
            servingLabel: "1 shaker (400 g)",
            servingGrams: 400,
            kcal: 620,
            proteinG: 54,
            carbsG: 72,
            fatG: 12
        )
        context.insert(custom)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<CustomFood>())
        #expect(fetched.count == 1)
        let foodItems = fetched.map(\.asFoodItem)
        let matches = FoodCatalog.search(foodItems + FoodCatalog.all, query: "mass shake")
        #expect(matches.first?.id == "custom:\(custom.clientId)")
        #expect(matches.first?.kcal == 620)
        #expect(matches.first?.proteinG == 54)
    }
}
