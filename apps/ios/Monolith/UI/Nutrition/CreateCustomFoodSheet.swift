import DesignSystem
import SwiftData
import SwiftUI

/// N1: Create a reusable custom food saved to SwiftData and synced to `public.custom_foods`.
struct CreateCustomFoodSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let onCreated: (CustomFood, Bool) -> Void

    @State private var name = ""
    @State private var servingLabel = "100 g"
    @State private var servingGrams = "100"
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var logNow = true

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && Int(kcal) != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "Create custom food") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                    Text("Saved custom foods appear in Search and Recents across your devices.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)

                    StitchInputField(label: "Food name", tag: "", text: $name)
                    HStack(spacing: MonoSpacing.s8) {
                        StitchInputField(label: "Serving label", tag: "", text: $servingLabel)
                        StitchInputField(label: "Serving (g)", tag: "", text: $servingGrams, keyboard: .decimalPad)
                    }
                    StitchInputField(label: "Calories (kcal)", tag: "", text: $kcal, keyboard: .numberPad)
                    HStack(spacing: MonoSpacing.s8) {
                        StitchInputField(label: "Protein (g)", tag: "", text: $protein, keyboard: .decimalPad)
                        StitchInputField(label: "Carbs (g)", tag: "", text: $carbs, keyboard: .decimalPad)
                        StitchInputField(label: "Fat (g)", tag: "", text: $fat, keyboard: .decimalPad)
                    }

                    Toggle(isOn: $logNow) {
                        Text("Log to today's diary immediately")
                            .font(MonoFont.body())
                            .foregroundStyle(MonoColor.textPrimary)
                    }
                    .toggleStyle(.switch)
                    .tint(MonoColor.primary)
                    .padding(.vertical, MonoSpacing.s4)

                    PrimaryButton(title: logNow ? "Save & log food →" : "Save custom food →", enabled: canSave) {
                        save()
                    }
                }
                .padding(MonoSpacing.s16)
            }
        }
        .monoScreen()
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let food = CustomFood(
            name: trimmed,
            servingLabel: servingLabel.trimmingCharacters(in: .whitespacesAndNewlines),
            servingGrams: parseDouble(servingGrams) ?? 100,
            kcal: Int(kcal) ?? 0,
            proteinG: parseDouble(protein) ?? 0,
            carbsG: parseDouble(carbs) ?? 0,
            fatG: parseDouble(fat) ?? 0
        )
        context.insert(food)
        try? context.save()
        let payload = CustomFoodSync.Payload(from: food)
        Task { await CustomFoodSync.push(payload) }
        onCreated(food, logNow)
        dismiss()
    }

    private func parseDouble(_ value: String) -> Double? {
        Double(value.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }
}
