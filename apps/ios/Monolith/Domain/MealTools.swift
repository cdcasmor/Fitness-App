import Foundation

/// Re-logging (approved 18 Dec): log a meal again, copy yesterday's meals, save a meal for later. Pure.
@MainActor
enum MealTools {
    /// Meals (not water) logged on `day`, oldest first.
    static func meals(on day: Date, from entries: [FoodEntry], calendar: Calendar) -> [FoodEntry] {
        entries.filter { $0.waterMl == 0 && calendar.isDate($0.loggedAt, inSameDayAs: day) }
            .sorted { $0.loggedAt < $1.loggedAt }
    }

    /// New entries with the same name, macros and breakdown, logged at `date`.
    static func copies(of entries: [FoodEntry], at date: Date) -> [FoodEntry] {
        entries.filter { $0.waterMl == 0 }.map { e in
            let copy = FoodEntry(name: e.name, kcal: e.kcal, proteinG: e.proteinG, carbsG: e.carbsG, fatG: e.fatG, at: date)
            copy.itemsJSON = e.itemsJSON
            return copy
        }
    }

    /// A saved meal is a custom food with one "1 meal" serving, so it syncs, searches and shows in Recents
    /// like any other custom food. Its weight is the breakdown's total when there is one.
    static func savedMeal(from entry: FoodEntry, clientId: String = UUID().uuidString.lowercased()) -> CustomFood {
        let grams = entry.items.reduce(0) { $0 + $1.grams }
        return CustomFood(clientId: clientId, name: String(entry.name.prefix(80)), servingLabel: "1 meal",
                          servingGrams: grams > 0 ? (grams * 10).rounded() / 10 : 100, kcal: entry.kcal,
                          proteinG: entry.proteinG, carbsG: entry.carbsG, fatG: entry.fatG)
    }
}

/// "Close your macros" (approved 18 Dec): in the evening, when protein is short, suggest a few of the
/// lifter's own foods (recents, favourites, custom) and a serving that closes the gap within calories. Pure.
enum MacroCloser {
    struct Suggestion: Equatable, Identifiable {
        let item: FoodItem
        let servings: Double
        var id: String { item.id }
        var proteinG: Double { (item.proteinG * servings).rounded() }
        var kcal: Int { Int((Double(item.kcal) * servings).rounded()) }
    }

    static let minGapG = 15.0
    static let fromHour = 15
    static let servingSteps: [Double] = [0.5, 1, 1.5, 2]

    static func shouldShow(proteinLeftG: Double, hour: Int) -> Bool { proteinLeftG >= minGapG && hour >= fromHour }

    static func suggest(proteinLeftG: Double, kcalLeft: Int, candidates: [FoodItem], limit: Int = 3) -> [Suggestion] {
        guard proteinLeftG >= minGapG else { return [] }
        let budget = Double(max(kcalLeft, 0) + 100) // a small overshoot is fine to hit protein
        var seen: Set<String> = []
        let options: [(Suggestion, Double, Int)] = candidates.compactMap { item in
            let key = item.name.lowercased()
            guard item.proteinG > 0, item.kcal > 0, key != "water", seen.insert(key).inserted,
                  item.proteinG * 4 / Double(item.kcal) >= 0.25 else { return nil } // ≥ 25 % of kcal from protein
            let fits = servingSteps.filter { Double(item.kcal) * $0 <= budget }
            guard let best = fits.min(by: { abs($0 * item.proteinG - proteinLeftG) < abs($1 * item.proteinG - proteinLeftG) })
            else { return nil }
            let s = Suggestion(item: item, servings: best)
            return (s, min(s.proteinG, proteinLeftG) / proteinLeftG, s.kcal)
        }
        return options
            .sorted { $0.1 == $1.1 ? $0.2 < $1.2 : $0.1 > $1.1 }
            .prefix(limit).map(\.0)
    }
}
