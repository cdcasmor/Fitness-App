import Testing
@testable import Monolith

@Suite("Portion step")
struct PortionTests {
    private let chips = FoodItem(id: "off:1", name: "Test chips", servingLabel: "100 g", kcal: 571,
                                 proteinG: 7, carbsG: 45, fatG: 40, category: "Snack")
    private let eggs = FoodItem(id: "eggs", name: "Whole eggs", servingLabel: "3 eggs", kcal: 215,
                                proteinG: 19, carbsG: 1, fatG: 15, category: "Protein")

    @Test func readsTheServingWeight() {
        #expect(Portion.baseAmount("100 g")?.value == 100)
        #expect(Portion.baseAmount("150 g cooked")?.value == 150)
        #expect(Portion.baseAmount("250ml")?.suffix == "ml")
        #expect(Portion.baseAmount("3 eggs") == nil)
        #expect(Portion.baseAmount("Last logged") == nil)
    }

    @Test func weighedFoodsStartAtOneServingInGrams() {
        #expect(Portion.defaultChoice(for: chips) == .init(unit: .grams, amount: 100))
        #expect(Portion.defaultChoice(for: eggs) == .init(unit: .servings, amount: 1))
    }

    @Test func thirtyGramsOfAPer100gFoodScalesTheMacros() {
        let e = Portion.entry(chips, choice: .init(unit: .grams, amount: 30))
        #expect(e.kcal == 171)
        #expect(e.proteinG == 2.1)
        #expect(e.fatG == 12)
        #expect(e.name == "Test chips (30 g)")
    }

    @Test func smallPortionsAreNotRoundedUpToAQuarterServing() {
        #expect(Portion.entry(chips, choice: .init(unit: .grams, amount: 10)).kcal == 57)
    }

    @Test func servingsMultiplyAndOneServingKeepsThePlainName() {
        #expect(Portion.entry(eggs, choice: .init(unit: .servings, amount: 1.5)).kcal == 323)
        #expect(Portion.entry(eggs, choice: .init(unit: .servings, amount: 1)).name == "Whole eggs")
        #expect(Portion.label(.init(unit: .servings, amount: 1.25), item: eggs) == "1.25 servings")
    }
}
