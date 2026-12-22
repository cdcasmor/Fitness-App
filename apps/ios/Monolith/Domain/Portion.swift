import Foundation

/// How much of a food was eaten (owner, 22 Dec): every searched, scanned, recent or favourite food gets a
/// portion step before it is logged. Foods with a weight serving ("100 g", "150 g cooked", "250 ml") are
/// portioned in grams/ml by default; anything else ("3 eggs", "1 meal") in servings.
enum Portion {
    enum Unit: String, CaseIterable, Identifiable, Sendable {
        case grams, servings
        var id: String { rawValue }
    }

    struct Choice: Equatable, Sendable {
        var unit: Unit
        var amount: Double
    }

    /// Weight of one serving parsed from its label, with "g" or "ml" (ml treated 1:1 as grams).
    static func baseAmount(_ label: String) -> (value: Double, suffix: String)? {
        let pattern = #"^\s*(\d+(?:[.,]\d+)?)\s*(g|gr|grams?|ml)\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let m = regex.firstMatch(in: label, range: NSRange(label.startIndex..., in: label)),
              let numRange = Range(m.range(at: 1), in: label),
              let unitRange = Range(m.range(at: 2), in: label),
              let value = Double(label[numRange].replacingOccurrences(of: ",", with: ".")),
              value > 0 else { return nil }
        let suffix = label[unitRange].lowercased() == "ml" ? "ml" : "g"
        return (value, suffix)
    }

    /// The default portion: one serving, in grams when the serving has a weight.
    static func defaultChoice(for item: FoodItem) -> Choice {
        if let base = baseAmount(item.servingLabel) { return Choice(unit: .grams, amount: base.value) }
        return Choice(unit: .servings, amount: 1)
    }

    /// Multiple of the food's listed serving that the choice represents.
    static func multiplier(_ choice: Choice, item: FoodItem) -> Double {
        switch choice.unit {
        case .servings: return max(0, choice.amount)
        case .grams:
            guard let base = baseAmount(item.servingLabel) else { return max(0, choice.amount) }
            return max(0, choice.amount) / base.value
        }
    }

    /// Quick picks for the unit: weights for grams, half steps for servings.
    static func presets(_ unit: Unit, item: FoodItem) -> [Double] {
        switch unit {
        case .servings: return [0.5, 1, 1.5, 2]
        case .grams:
            let base = baseAmount(item.servingLabel)?.value ?? 100
            return base == 100 ? [30, 50, 100, 150] : [base / 2, base, base * 1.5, base * 2].map { $0.rounded() }
        }
    }

    /// Step for the − / + buttons.
    static func step(_ unit: Unit) -> Double { unit == .grams ? 10 : 0.25 }

    /// Short label of the amount, e.g. "30 g", "250 ml", "1.5 servings".
    static func label(_ choice: Choice, item: FoodItem) -> String {
        let n = choice.amount == choice.amount.rounded() ? String(Int(choice.amount)) : String(format: "%g", (choice.amount * 100).rounded() / 100)
        switch choice.unit {
        case .grams: return "\(n) \(baseAmount(item.servingLabel)?.suffix ?? "g")"
        case .servings: return choice.amount == 1 ? "1 serving" : "\(n) servings"
        }
    }

    /// The food entry to log for this portion; the name carries the amount unless it is exactly one serving.
    static func entry(_ item: FoodItem, choice: Choice) -> FoodEntry {
        let mult = multiplier(choice, item: item)
        let isOneServing = abs(mult - 1) < 0.001
        let name = isOneServing ? item.name : "\(item.name) (\(label(choice, item: item)))"
        return FoodEntry(
            name: name,
            kcal: Int((Double(item.kcal) * mult).rounded()),
            proteinG: (item.proteinG * mult * 10).rounded() / 10,
            carbsG: (item.carbsG * mult * 10).rounded() / 10,
            fatG: (item.fatG * mult * 10).rounded() / 10
        )
    }
}
