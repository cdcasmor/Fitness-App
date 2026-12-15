import DesignSystem
import SwiftUI

/// Input field used by Nutrition sheets (`AddFoodSheet`, `TargetsSheet`).
struct StitchInputField: View {
    let label: String
    let tag: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: label, color: MonoColor.secondary)
            TextField("", text: $text)
                .focused($focused)
                .keyboardType(keyboard)
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceHigh, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(alignment: .bottom) {
                    if focused || !text.isEmpty {
                        Rectangle().fill(MonoColor.primary).frame(height: 2)
                    }
                }
        }
    }
}

/// Daily macro targets editor for calories, protein, carbs, and fat.
struct TargetsSheet: View {
    @Bindable var profile: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var calculate = true

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "Daily targets") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    MonoHeading(text: "Daily targets", size: MonoTypeSize.display3)
                    Picker("Mode", selection: $calculate) {
                        Text("Calculate for me").tag(true)
                        Text("Set manually").tag(false)
                    }
                    .pickerStyle(.segmented)
                    if calculate {
                        TargetsCalculatorView(profile: profile) { dismiss() }
                    } else {
                    StitchInputField(label: "Calories (kcal)", tag: "", text: $kcal, keyboard: .numberPad)
                    StitchInputField(label: "Protein (g)", tag: "", text: $protein, keyboard: .numberPad)
                    StitchInputField(label: "Carbs (g)", tag: "", text: $carbs, keyboard: .numberPad)
                    StitchInputField(label: "Fat (g)", tag: "", text: $fat, keyboard: .numberPad)
                    PrimaryButton(title: "Save targets") {
                        profile.kcalTarget = Int(kcal) ?? 0
                        profile.proteinTargetG = Int(protein) ?? 0
                        profile.carbsTargetG = Int(carbs) ?? 0
                        profile.fatTargetG = Int(fat) ?? 0
                        dismiss()
                    }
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

/// Preview sheet when tapping the meal photo tile.
struct VisionPreviewSheet: View {
    let onManualEntry: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "Photo meal log") { dismiss() }
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoHeading(text: "Photo meal log", size: MonoTypeSize.display3)
                Text("Photo-based meal recognition with portion sliders and user confirmation is coming soon. Nothing is ever logged until you confirm.")
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.secondary)
                Spacer()
                PrimaryButton(title: "Search or quick add") {
                    dismiss()
                    onManualEntry()
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
    }
}

@MainActor
func nutritionSheetHeader(title: String, onClose: @escaping () -> Void) -> some View {
    HStack {
        MonoLabel(text: title, color: MonoColor.primary)
        Spacer()
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: MonoTypeSize.body, weight: .semibold))
                .foregroundStyle(MonoColor.secondary)
                .frame(width: 36, height: 36)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
    }
    .padding(.horizontal, MonoSpacing.s16)
    .padding(.vertical, MonoSpacing.s12)
    .background(MonoColor.surface)
}
