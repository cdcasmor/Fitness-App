import Foundation

/// One food inside a logged meal (e.g. "Roast chicken, 180 g, 300 kcal").
struct FoodItemLine: Codable, Equatable, Sendable, Identifiable {
    var id: String { "\(name)-\(Int(grams))-\(kcal)" }
    var name: String
    var grams: Double
    var kcal: Int
    var protein: Double
    var carbs: Double
    var fat: Double
}

extension FoodEntry {
    /// The meal's breakdown; empty for quick-adds and entries logged before breakdowns were kept.
    var items: [FoodItemLine] {
        get {
            guard !itemsJSON.isEmpty, let data = itemsJSON.data(using: .utf8) else { return [] }
            return (try? JSONDecoder().decode([FoodItemLine].self, from: data)) ?? []
        }
        set {
            guard !newValue.isEmpty, let data = try? JSONEncoder().encode(newValue) else { itemsJSON = ""; return }
            itemsJSON = String(decoding: data, as: UTF8.self)
        }
    }
}
