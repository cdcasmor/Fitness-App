import DesignSystem
import SwiftUI

/// Extracted row and quick-add form for `AddFoodSheet` (keeps files <= 200 lines).
struct FoodPickerRow: View {
    let item: FoodItem
    let servings: Double
    let isFavourite: Bool
    let onToggleFavourite: () -> Void
    let onSelect: () -> Void

    var body: some View {
        let scaledKcal = Int((Double(item.kcal) * servings).rounded())
        HStack(spacing: MonoSpacing.s12) {
            Button(action: onToggleFavourite) {
                Image(systemName: isFavourite ? "star.fill" : "star")
                    .foregroundStyle(isFavourite ? MonoColor.primary : MonoColor.secondary)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavourite ? "Remove from favourites" : "Add to favourites")

            Button(action: onSelect) {
                HStack {
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        Text(item.name)
                            .font(MonoFont.body())
                            .foregroundStyle(MonoColor.textPrimary)
                            .multilineTextAlignment(.leading)
                        Text("\(item.servingLabel) · P \(Int((item.proteinG * servings).rounded()))g · C \(Int((item.carbsG * servings).rounded()))g · F \(Int((item.fatG * servings).rounded()))g")
                            .font(MonoFont.body(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                    Spacer()
                    Text("\(scaledKcal)")
                        .font(MonoFont.mono(MonoTypeSize.body))
                        .foregroundStyle(MonoColor.primary)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}

struct QuickAddFoodForm: View {
    let onAdd: (FoodEntry) -> Void
    @State private var name = ""
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            StitchInputField(label: "Meal or item name", tag: "", text: $name)
            StitchInputField(label: "Calories (kcal)", tag: "", text: $kcal, keyboard: .numberPad)
            StitchInputField(label: "Protein (g)", tag: "", text: $protein, keyboard: .decimalPad)
            StitchInputField(label: "Carbs (g)", tag: "", text: $carbs, keyboard: .decimalPad)
            StitchInputField(label: "Fat (g)", tag: "", text: $fat, keyboard: .decimalPad)
            PrimaryButton(
                title: "Log food",
                enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty && Int(kcal) != nil
            ) {
                onAdd(FoodEntry(
                    name: name.trimmingCharacters(in: .whitespaces),
                    kcal: Int(kcal) ?? 0,
                    proteinG: Double(protein) ?? 0,
                    carbsG: Double(carbs) ?? 0,
                    fatG: Double(fat) ?? 0
                ))
            }
        }
    }
}
