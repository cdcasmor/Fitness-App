import DesignSystem
import SwiftData
import SwiftUI

/// Close-your-macros and re-logging for the Nutrition tab (approved 18 Dec).
extension NutritionView {
    var yesterday: [FoodEntry] {
        guard let day = cal.date(byAdding: .day, value: -1, to: .now) else { return [] }
        return MealTools.meals(on: day, from: entries, calendar: cal)
    }

    func copyYesterday() {
        MealTools.copies(of: yesterday, at: .now).forEach { context.insert($0) }
        try? context.save()
    }

    func saveMeal(_ entry: FoodEntry) {
        let meal = MealTools.savedMeal(from: entry)
        context.insert(meal)
        try? context.save()
        let payload = CustomFoodSync.Payload(from: meal)
        Task { await CustomFoodSync.push(payload) }
    }

    /// Shown on today's view from 3 pm when protein is 15 g+ short and one of your foods can close it.
    var closer: MacroCloserCard? {
        let proteinLeft = Double(profile.proteinTargetG) - today.reduce(0) { $0 + $1.proteinG }
        let hour = cal.component(.hour, from: .now)
        guard profile.proteinTargetG > 0, MacroCloser.shouldShow(proteinLeftG: proteinLeft, hour: hour) else { return nil }
        let kcalLeft = profile.kcalTarget - today.reduce(0) { $0 + $1.kcal }
        let recents = FoodCatalog.recents(from: entries, limit: 40)
        let candidates = customFoods.map(\.asFoodItem) + FoodCatalog.favourites(ids: profile.favoriteFoodIds, recents: recents) + recents
        let picks = MacroCloser.suggest(proteinLeftG: proteinLeft, kcalLeft: kcalLeft, candidates: candidates)
        guard !picks.isEmpty else { return nil }
        return MacroCloserCard(proteinLeftG: proteinLeft, kcalLeft: kcalLeft, suggestions: picks) { s in
            context.insert(FoodCatalog.makeEntry(from: s.item, servings: s.servings))
            try? context.save()
        }
    }
}
