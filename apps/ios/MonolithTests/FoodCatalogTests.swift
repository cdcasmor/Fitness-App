import Foundation
import Testing
@testable import Monolith

struct FoodCatalogTests {
    @Test func searchMatchesNameCategoryAndServing() {
        let chicken = FoodCatalog.search(query: "chicken")
        #expect(chicken.contains { $0.id == "chicken_breast" })
        #expect(chicken.contains { $0.id == "chicken_rice_bowl" })

        let dairy = FoodCatalog.search(query: "dairy")
        #expect(dairy.contains { $0.id == "greek_yogurt_0" })

        #expect(FoodCatalog.search(query: "  ").count == FoodCatalog.all.count)
    }

    @Test func recentsDeduplicatesCaseInsensitivelyAndSortsNewestFirst() {
        let now = Date()
        let entries = [
            FoodEntry(name: "Oats", kcal: 300, proteinG: 10, carbsG: 54, fatG: 5, at: now.addingTimeInterval(-3600)),
            FoodEntry(name: "Chicken Bowl", kcal: 550, proteinG: 50, carbsG: 60, fatG: 10, at: now),
            FoodEntry(name: "oats", kcal: 320, proteinG: 12, carbsG: 55, fatG: 5, at: now.addingTimeInterval(-600)),
        ]
        let recents = FoodCatalog.recents(from: entries)
        #expect(recents.count == 2)
        #expect(recents[0].name == "Chicken Bowl")
        #expect(recents[1].kcal == 320)
    }

    @Test func scalingAdjustsMacrosAndLabel() throws {
        let oats = try #require(FoodCatalog.all.first { $0.id == "rolled_oats" })
        let half = FoodCatalog.makeEntry(from: oats, servings: 0.5)
        #expect(half.kcal == 152)
        #expect(half.name == "Rolled Oats (0.5×)")

        let single = FoodCatalog.makeEntry(from: oats, servings: 1.0)
        #expect(single.kcal == 304)
        #expect(single.name == "Rolled Oats")
    }

    @Test func favouritesResolvesCatalogAndRecentIds() {
        let recent = FoodItem(id: "recent:steak", name: "Steak", servingLabel: "Last logged", kcal: 400, proteinG: 45, carbsG: 0, fatG: 20, category: "Recent")
        let favs = FoodCatalog.favourites(ids: ["whey_scoop", "recent:steak"], recents: [recent])
        #expect(favs.count == 2)
        #expect(favs.contains { $0.id == "whey_scoop" })
        #expect(favs.contains { $0.id == "recent:steak" })
    }
}
