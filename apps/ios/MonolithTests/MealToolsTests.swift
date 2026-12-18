import Foundation
import Testing
@testable import Monolith

/// Approved 18 Dec: close your macros, log again / copy yesterday, saved meals.
@MainActor
@Suite("Meal tools")
struct MealToolsTests {
    private func food(_ name: String, kcal: Int, p: Double) -> FoodItem {
        FoodItem(id: "t:\(name)", name: name, servingLabel: "100 g", kcal: kcal, proteinG: p, carbsG: 0, fatG: 0, category: "Test")
    }

    @Test func suggestsProteinDenseFoodsThatFitTheCalories() {
        let picks = MacroCloser.suggest(proteinLeftG: 40, kcalLeft: 400, candidates: [
            food("Greek yogurt", kcal: 100, p: 10),
            food("Chicken breast", kcal: 165, p: 31),
            food("Crisps", kcal: 530, p: 6),
            food("Water", kcal: 0, p: 0),
        ])
        #expect(picks.map(\.item.name) == ["Chicken breast", "Greek yogurt"])
        #expect(picks[0].servings == 1.5) // 46 g is closest to 40 g within 500 kcal
        #expect(picks[1].servings == 2)
    }

    @Test func nothingWhenTheGapIsSmallOrItIsEarly() {
        #expect(MacroCloser.suggest(proteinLeftG: 10, kcalLeft: 500, candidates: [food("Tuna", kcal: 120, p: 26)]).isEmpty)
        #expect(!MacroCloser.shouldShow(proteinLeftG: 40, hour: 11))
        #expect(MacroCloser.shouldShow(proteinLeftG: 40, hour: 18))
    }

    @Test func copiesKeepTheBreakdownAndSkipWater() {
        let meal = FoodEntry(name: "Lunch", kcal: 600, proteinG: 40, carbsG: 60, fatG: 20, at: .distantPast)
        meal.items = [FoodItemLine(name: "Rice", grams: 200, kcal: 260, protein: 5, carbs: 56, fat: 1)]
        let water = FoodEntry(name: "Water", kcal: 0, proteinG: 0, carbsG: 0, fatG: 0)
        water.waterMl = 500
        let now = Date()
        let copies = MealTools.copies(of: [meal, water], at: now)
        #expect(copies.count == 1)
        #expect(copies[0].loggedAt == now && copies[0].items.count == 1 && copies[0].kcal == 600)
    }

    @Test func savedMealIsOneServingWithTheBreakdownWeight() {
        let meal = FoodEntry(name: "Post-workout bowl", kcal: 700, proteinG: 50, carbsG: 80, fatG: 15)
        meal.items = [FoodItemLine(name: "Rice", grams: 250, kcal: 325, protein: 6, carbs: 70, fat: 1),
                      FoodItemLine(name: "Chicken", grams: 180, kcal: 297, protein: 56, carbs: 0, fat: 6)]
        let saved = MealTools.savedMeal(from: meal, clientId: "fixed")
        #expect(saved.servingLabel == "1 meal" && saved.servingGrams == 430 && saved.kcal == 700)
    }
}
