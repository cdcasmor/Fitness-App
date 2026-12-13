import Foundation

/// Curated built-in food database, search, recents deduplication, favourites, and serving math (F7).
struct FoodItem: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
    let servingLabel: String
    let kcal: Int
    let proteinG: Double
    let carbsG: Double
    let fatG: Double
    let category: String
}

enum FoodCatalog {
    static let all: [FoodItem] = [
        // Proteins
        .init(id: "chicken_breast", name: "Grilled Chicken Breast", servingLabel: "150 g cooked", kcal: 248, proteinG: 46, carbsG: 0, fatG: 5, category: "Protein"),
        .init(id: "ground_beef_93", name: "Lean Ground Beef 93/7", servingLabel: "150 g cooked", kcal: 255, proteinG: 39, carbsG: 0, fatG: 10, category: "Protein"),
        .init(id: "salmon_fillet", name: "Atlantic Salmon Fillet", servingLabel: "150 g cooked", kcal: 309, proteinG: 33, carbsG: 0, fatG: 19, category: "Protein"),
        .init(id: "sirloin_steak", name: "Top Sirloin Steak", servingLabel: "170 g cooked", kcal: 310, proteinG: 48, carbsG: 0, fatG: 12, category: "Protein"),
        .init(id: "turkey_breast", name: "Ground Turkey 93/7", servingLabel: "150 g cooked", kcal: 240, proteinG: 36, carbsG: 0, fatG: 10, category: "Protein"),
        .init(id: "whole_eggs_3", name: "Whole Eggs (3 large)", servingLabel: "3 eggs", kcal: 215, proteinG: 19, carbsG: 1, fatG: 15, category: "Protein"),
        .init(id: "egg_whites", name: "Liquid Egg Whites", servingLabel: "150 g", kcal: 78, proteinG: 16, carbsG: 1, fatG: 0, category: "Protein"),
        .init(id: "greek_yogurt_0", name: "Greek Yogurt 0%", servingLabel: "200 g", kcal: 118, proteinG: 20, carbsG: 7, fatG: 0, category: "Dairy"),
        .init(id: "cottage_cheese", name: "Low-Fat Cottage Cheese", servingLabel: "200 g", kcal: 164, proteinG: 24, carbsG: 7, fatG: 4, category: "Dairy"),
        .init(id: "whey_scoop", name: "Whey Protein Isolate", servingLabel: "1 scoop (32 g)", kcal: 120, proteinG: 26, carbsG: 2, fatG: 1, category: "Supplement"),
        .init(id: "tuna_pouch", name: "Light Tuna in Water", servingLabel: "1 pouch (113 g)", kcal: 110, proteinG: 26, carbsG: 0, fatG: 1, category: "Protein"),
        .init(id: "shrimp_cooked", name: "Cooked Shrimp", servingLabel: "150 g", kcal: 149, proteinG: 34, carbsG: 0, fatG: 1, category: "Protein"),
        .init(id: "tofu_firm", name: "Extra Firm Tofu", servingLabel: "150 g", kcal: 145, proteinG: 16, carbsG: 3, fatG: 8, category: "Protein"),
        // Carbs
        .init(id: "white_rice", name: "Cooked White Rice", servingLabel: "200 g cooked", kcal: 260, proteinG: 5, carbsG: 57, fatG: 1, category: "Carbs"),
        .init(id: "jasmine_rice", name: "Cooked Jasmine Rice", servingLabel: "200 g cooked", kcal: 265, proteinG: 5, carbsG: 58, fatG: 0, category: "Carbs"),
        .init(id: "rolled_oats", name: "Rolled Oats", servingLabel: "80 g dry", kcal: 304, proteinG: 11, carbsG: 54, fatG: 5, category: "Carbs"),
        .init(id: "sweet_potato", name: "Baked Sweet Potato", servingLabel: "200 g", kcal: 180, proteinG: 4, carbsG: 41, fatG: 0, category: "Carbs"),
        .init(id: "yukon_potato", name: "Roasted Potatoes", servingLabel: "250 g", kcal: 215, proteinG: 5, carbsG: 48, fatG: 0, category: "Carbs"),
        .init(id: "sourdough_2", name: "Sourdough Bread", servingLabel: "2 slices (90 g)", kcal: 230, proteinG: 9, carbsG: 45, fatG: 1, category: "Carbs"),
        .init(id: "pasta_cooked", name: "Cooked Pasta", servingLabel: "200 g cooked", kcal: 316, proteinG: 12, carbsG: 62, fatG: 2, category: "Carbs"),
        .init(id: "bagel_plain", name: "Plain Bagel", servingLabel: "1 bagel (105 g)", kcal: 280, proteinG: 11, carbsG: 55, fatG: 2, category: "Carbs"),
        .init(id: "rice_cakes", name: "Plain Rice Cakes", servingLabel: "3 cakes", kcal: 105, proteinG: 2, carbsG: 22, fatG: 1, category: "Carbs"),
        .init(id: "banana_med", name: "Banana", servingLabel: "1 medium (120 g)", kcal: 105, proteinG: 1, carbsG: 27, fatG: 0, category: "Fruit"),
        .init(id: "blueberries", name: "Blueberries", servingLabel: "150 g", kcal: 85, proteinG: 1, carbsG: 21, fatG: 0, category: "Fruit"),
        .init(id: "apple_med", name: "Apple", servingLabel: "1 medium (180 g)", kcal: 95, proteinG: 0, carbsG: 25, fatG: 0, category: "Fruit"),
        // Fats
        .init(id: "avocado_half", name: "Avocado", servingLabel: "1/2 medium (75 g)", kcal: 120, proteinG: 2, carbsG: 6, fatG: 11, category: "Fat"),
        .init(id: "olive_oil", name: "Extra Virgin Olive Oil", servingLabel: "1 tbsp (14 g)", kcal: 120, proteinG: 0, carbsG: 0, fatG: 14, category: "Fat"),
        .init(id: "peanut_butter", name: "Natural Peanut Butter", servingLabel: "2 tbsp (32 g)", kcal: 190, proteinG: 8, carbsG: 6, fatG: 16, category: "Fat"),
        .init(id: "almonds_30g", name: "Raw Almonds", servingLabel: "30 g", kcal: 175, proteinG: 6, carbsG: 6, fatG: 15, category: "Fat"),
        // Produce & Meals
        .init(id: "broccoli", name: "Steamed Broccoli", servingLabel: "150 g", kcal: 52, proteinG: 4, carbsG: 10, fatG: 1, category: "Produce"),
        .init(id: "spinach", name: "Baby Spinach", servingLabel: "100 g", kcal: 23, proteinG: 3, carbsG: 4, fatG: 0, category: "Produce"),
        .init(id: "chicken_rice_bowl", name: "Chicken & Rice Bowl", servingLabel: "1 bowl", kcal: 560, proteinG: 52, carbsG: 64, fatG: 10, category: "Meal"),
        .init(id: "protein_oats", name: "Protein Oats & Berries", servingLabel: "1 bowl", kcal: 485, proteinG: 38, carbsG: 65, fatG: 8, category: "Meal"),
        .init(id: "whey_banana_shake", name: "Whey & Banana Shake", servingLabel: "1 shake", kcal: 245, proteinG: 28, carbsG: 30, fatG: 2, category: "Meal"),
        .init(id: "protein_bar", name: "Protein Bar", servingLabel: "1 bar (60 g)", kcal: 210, proteinG: 20, carbsG: 22, fatG: 7, category: "Snack"),
    ]

    /// Searches a list of foods by name, category, or serving label.
    static func search(_ items: [FoodItem] = all, query: String) -> [FoodItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return items }
        return items.filter { item in
            item.name.lowercased().contains(q)
                || item.category.lowercased().contains(q)
                || item.servingLabel.lowercased().contains(q)
        }
    }

    /// Deduplicates recent `FoodEntry` logs (most recent first) into re-loggable `FoodItem` rows.
    static func recents(from entries: [FoodEntry], limit: Int = 15) -> [FoodItem] {
        var seen: Set<String> = []
        var out: [FoodItem] = []
        for entry in entries.sorted(by: { $0.loggedAt > $1.loggedAt }) {
            let key = entry.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty, seen.insert(key).inserted else { continue }
            out.append(FoodItem(
                id: "recent:\(key)",
                name: entry.name,
                servingLabel: "Last logged",
                kcal: entry.kcal,
                proteinG: entry.proteinG,
                carbsG: entry.carbsG,
                fatG: entry.fatG,
                category: "Recent"
            ))
            if out.count >= limit { break }
        }
        return out
    }

    /// Resolves favourited items across the built-in catalog and recent logs.
    static func favourites(ids: [String], recents: [FoodItem]) -> [FoodItem] {
        let idSet = Set(ids)
        let combined = all + recents
        var seen: Set<String> = []
        return combined.filter { idSet.contains($0.id) && seen.insert($0.id).inserted }
    }

    /// Scales a `FoodItem` by a serving multiplier into a new `FoodEntry`.
    static func makeEntry(from item: FoodItem, servings: Double) -> FoodEntry {
        let mult = max(0.25, servings)
        let suffix = mult == 1 ? "" : " (\(Format.kg(mult))×)"
        return FoodEntry(
            name: "\(item.name)\(suffix)",
            kcal: Int((Double(item.kcal) * mult).rounded()),
            proteinG: (item.proteinG * mult * 10).rounded() / 10,
            carbsG: (item.carbsG * mult * 10).rounded() / 10,
            fatG: (item.fatG * mult * 10).rounded() / 10
        )
    }
}
