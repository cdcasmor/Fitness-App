import DesignSystem
import SwiftUI

/// N4: Stitch-styled input field (`surfaceHigh`, top-right `INPUT_XX` tag, 2 px lime focus bar).
struct StitchInputField: View {
    let label: String
    let tag: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            HStack {
                MonoLabel(text: label, color: MonoColor.secondary)
                Spacer()
                Text(tag)
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(focused ? MonoColor.primary : MonoColor.secondary)
            }
            TextField("", text: $text)
                .focused($focused)
                .keyboardType(keyboard)
                .font(MonoFont.mono(MonoTypeSize.body))
                .foregroundStyle(MonoColor.textPrimary)
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceHigh)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                .overlay(alignment: .bottom) {
                    if focused || !text.isEmpty {
                        Rectangle().fill(MonoColor.primary).frame(height: 2)
                    }
                }
        }
    }
}

/// N4: Add Food modal with Stitch title bar (`×` close button) and Stitch input fields.
struct AddFoodSheet: View {
    let onAdd: (FoodEntry) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var kcal = ""
    @State private var p = ""
    @State private var c = ""
    @State private var f = ""

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(title: "FOOD_LOG // ADD ENTRY") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    MonoHeading(text: "Add food", size: MonoTypeSize.display3)
                    StitchInputField(label: "MEAL OR ITEM NAME", tag: "INPUT_01", text: $name)
                    StitchInputField(label: "CALORIES (KCAL)", tag: "INPUT_02", text: $kcal, keyboard: .numberPad)
                    StitchInputField(label: "PROTEIN (G)", tag: "INPUT_03", text: $p, keyboard: .decimalPad)
                    StitchInputField(label: "CARBS (G)", tag: "INPUT_04", text: $c, keyboard: .decimalPad)
                    StitchInputField(label: "FAT (G)", tag: "INPUT_05", text: $f, keyboard: .decimalPad)
                    PrimaryButton(
                        title: "Log entry →",
                        enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty && Int(kcal) != nil
                    ) {
                        onAdd(FoodEntry(
                            name: name.trimmingCharacters(in: .whitespaces),
                            kcal: Int(kcal) ?? 0,
                            proteinG: Double(p) ?? 0,
                            carbsG: Double(c) ?? 0,
                            fatG: Double(f) ?? 0
                        ))
                    }
                }
                .padding(MonoSpacing.s16)
            }
        }
        .monoScreen()
    }
}

/// N2/N4: Daily macro targets editor for CALORIES, PROTEIN, CARBS, and FAT.
struct TargetsSheet: View {
    @Bindable var profile: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(title: "FUEL // DAILY TARGETS") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    MonoHeading(text: "Daily targets", size: MonoTypeSize.display3)
                    Text("Set your daily targets now. Automatic targets that adapt to your weight trend arrive in M6.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                    StitchInputField(label: "CALORIES (KCAL)", tag: "INPUT_01", text: $kcal, keyboard: .numberPad)
                    StitchInputField(label: "PROTEIN (G)", tag: "INPUT_02", text: $protein, keyboard: .numberPad)
                    StitchInputField(label: "CARBS (G)", tag: "INPUT_03", text: $carbs, keyboard: .numberPad)
                    StitchInputField(label: "FAT (G)", tag: "INPUT_04", text: $fat, keyboard: .numberPad)
                    PrimaryButton(title: "Save targets →") {
                        profile.kcalTarget = Int(kcal) ?? 0
                        profile.proteinTargetG = Int(protein) ?? 0
                        profile.carbsTargetG = Int(carbs) ?? 0
                        profile.fatTargetG = Int(fat) ?? 0
                        dismiss()
                    }
                }
                .padding(MonoSpacing.s16)
            }
        }
        .monoScreen()
        .onAppear {
            kcal = profile.kcalTarget > 0 ? "\(profile.kcalTarget)" : ""
            protein = profile.proteinTargetG > 0 ? "\(profile.proteinTargetG)" : ""
            carbs = profile.carbsTargetG > 0 ? "\(profile.carbsTargetG)" : ""
            fat = profile.fatTargetG > 0 ? "\(profile.fatTargetG)" : ""
        }
    }
}

/// N3: Preview sheet when tapping the dashed AI Food Camera tile (ships in M6).
struct VisionPreviewSheet: View {
    let onManualEntry: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            sheetHeader(title: "FOOD_LOG // VISION") { dismiss() }
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoHeading(text: "AI Food Camera", size: MonoTypeSize.display3)
                Text("Photo-based meal recognition with portion sliders and user confirmation ships in M6. Nothing is ever logged until you confirm.")
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.secondary)
                Spacer()
                PrimaryButton(title: "Type it instead →") {
                    dismiss()
                    onManualEntry()
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
    }
}

private func sheetHeader(title: String, onClose: @escaping () -> Void) -> some View {
    HStack {
        MonoLabel(text: title, color: MonoColor.primary)
        Spacer()
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: MonoTypeSize.body, weight: .semibold))
                .foregroundStyle(MonoColor.secondary)
                .frame(width: 36, height: 36)
                .background(MonoColor.surfaceLow)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
    }
    .padding(.horizontal, MonoSpacing.s16)
    .padding(.vertical, MonoSpacing.s12)
    .background(MonoColor.surface)
    .overlay(alignment: .bottom) {
        Rectangle().fill(MonoColor.outlineGhost).frame(height: 1)
    }
}
