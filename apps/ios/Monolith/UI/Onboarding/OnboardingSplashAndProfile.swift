import DesignSystem
import SwiftUI

/// Sector 00 Splash (`sector_00_monolith_splash_screen`).
struct WelcomeStep: View {
    let onStart: () -> Void

    var body: some View {
        ZStack {
            cornerBrackets
            VStack(spacing: MonoSpacing.s24) {
                Spacer()
                VStack(spacing: MonoSpacing.s16) {
                    Text("MONOLITH")
                        .font(MonoFont.display(MonoTypeSize.display1))
                        .foregroundStyle(MonoColor.textPrimary)
                        .tracking(2)
                    Rectangle().fill(MonoColor.primary).frame(width: 220, height: 3)
                    Text("Engineered strength progression.")
                        .font(MonoFont.body(MonoTypeSize.body))
                        .foregroundStyle(MonoColor.secondary)
                        .multilineTextAlignment(.center)
                }
                Spacer()
                VStack(spacing: MonoSpacing.s12) {
                    HStack(spacing: 0) {
                        Rectangle().fill(MonoColor.primary).frame(width: 72, height: 2)
                        Rectangle().fill(MonoColor.surfaceHighest).frame(width: 48, height: 2)
                    }
                    PrimaryButton(title: "Start your profile →", action: onStart)
                    MonoLabel(text: "18+ ONLY · PRIVATE & ENCRYPTED", color: MonoColor.secondary)
                }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
    }

    private var cornerBrackets: some View {
        VStack {
            HStack { bracket(top: true, left: true); Spacer(); bracket(top: true, left: false) }
            Spacer()
            HStack { bracket(top: false, left: true); Spacer(); bracket(top: false, left: false) }
        }
        .padding(MonoSpacing.s12)
        .allowsHitTesting(false)
    }

    private func bracket(top: Bool, left: Bool) -> some View {
        Rectangle().fill(Color.clear).frame(width: 18, height: 18)
            .overlay(alignment: top ? .top : .bottom) { Rectangle().fill(MonoColor.primary.opacity(0.45)).frame(height: 1.5) }
            .overlay(alignment: left ? .leading : .trailing) { Rectangle().fill(MonoColor.primary.opacity(0.45)).frame(width: 1.5) }
    }
}

/// Step 1 (U2): Google-prefilled editable profile + quick age picker + region-defaulted measurements.
struct ProfileStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    @State private var showDatePicker = false

    var body: some View {
        StepShell(index: 1, title: "About you", next: "Continue →", enabled: draft.isAdult, action: next) {
            if let url = URL(string: draft.avatarURL), !draft.avatarURL.isEmpty {
                HStack(spacing: MonoSpacing.s12) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill().allowsHitTesting(false)
                    } placeholder: {
                        Circle().fill(MonoColor.surfaceContainer)
                    }
                    .frame(width: 48, height: 48)
                    .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        MonoLabel(text: "PREFILLED FROM GOOGLE", color: MonoColor.primary)
                        Text("You can edit any detail below.")
                            .font(MonoFont.body(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                }
            }

            underlinedRow(label: "NAME", placeholder: "Your name", text: $draft.displayName)
            underlinedRow(label: "EMAIL", placeholder: "you@example.com", text: $draft.email, keyboard: .emailAddress)

            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                Button { showDatePicker.toggle() } label: {
                    HStack {
                        MonoLabel(text: "DATE OF BIRTH", color: MonoColor.primary)
                        Spacer()
                        Text("\(OnboardingFormatting.dobDisplay(draft.dob)) (\(draft.ageYears))")
                            .font(MonoFont.mono(MonoTypeSize.body))
                            .foregroundStyle(draft.isAdult ? MonoColor.textPrimary : MonoColor.tertiary)
                    }
                    .padding(.vertical, MonoSpacing.s12)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(showDatePicker ? MonoColor.primary : MonoColor.outlineGhost).frame(height: showDatePicker ? 2 : 1)
                    }
                }
                .buttonStyle(.plain)

                if showDatePicker {
                    DatePicker("", selection: $draft.dob, in: ...Date.now, displayedComponents: .date)
                        .labelsHidden().datePickerStyle(.wheel).colorScheme(.dark)
                        .frame(maxWidth: .infinity).background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                }
            }

            if !draft.isAdult {
                Text("MONOLITH IS FOR ATHLETES 18 AND OVER. ADJUST DATE OF BIRTH TO CONTINUE.")
                    .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.tertiary)
                    .padding(MonoSpacing.s12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }

            HStack(spacing: 0) {
                segmentCell("METRIC (KG/CM)", active: draft.units == .metric) { draft.units = .metric }
                segmentCell("IMPERIAL (LB/IN)", active: draft.units == .imperial) { draft.units = .imperial }
            }

            HStack(spacing: MonoSpacing.s12) {
                underlinedRow(label: "WEIGHT (\(draft.units == .metric ? "KG" : "LB"))", placeholder: "78", text: $draft.weightKg, keyboard: .decimalPad)
                underlinedRow(label: "HEIGHT (\(draft.units == .metric ? "CM" : "IN"))", placeholder: "178", text: $draft.heightCm, keyboard: .decimalPad)
            }

            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "SEX (FOR BMR / ENERGY ESTIMATES)", color: MonoColor.secondary)
                HStack(spacing: 0) {
                    segmentCell("MALE", active: draft.sex == .male) { draft.sex = .male }
                    segmentCell("FEMALE", active: draft.sex == .female) { draft.sex = .female }
                    segmentCell("SKIP", active: draft.sex == .unspecified) { draft.sex = .unspecified }
                }
            }
        }
    }

    private func segmentCell(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(MonoFont.mono(MonoTypeSize.label2)).frame(maxWidth: .infinity, minHeight: 40)
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .background(active ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func underlinedRow(label: String, placeholder: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: label, color: MonoColor.primary)
            TextField("", text: text, prompt: Text(placeholder).font(MonoFont.body()).foregroundStyle(MonoColor.secondary))
                .keyboardType(keyboard).textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled(keyboard == .emailAddress)
                .font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                .padding(.vertical, MonoSpacing.s8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(text.wrappedValue.isEmpty ? MonoColor.outlineGhost : MonoColor.primary).frame(height: 1)
                }
        }
    }
}
