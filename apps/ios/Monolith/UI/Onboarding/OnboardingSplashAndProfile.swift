import DesignSystem
import SwiftUI

/// Sector 00 Splash (`sector_00_monolith_splash_screen`): OLED black, corner HUD brackets,
/// centered MONOLITH wordmark with Hyper-Lime underline bar, and entry CTA.
struct WelcomeStep: View {
    let onStart: () -> Void

    var body: some View {
        ZStack {
            cornerBrackets
            VStack(spacing: MonoSpacing.s24) {
                HStack {
                    MonoLabel(text: "SECTOR 00 // MONOLITH", color: MonoColor.secondary)
                    Spacer()
                    MonoLabel(text: "V1.0", color: MonoColor.primary)
                }
                Spacer()
                VStack(spacing: MonoSpacing.s16) {
                    Text("MONOLITH")
                        .font(MonoFont.display(MonoTypeSize.display1))
                        .foregroundStyle(MonoColor.textPrimary)
                        .tracking(2)
                    Rectangle()
                        .fill(MonoColor.primary)
                        .frame(width: 220, height: 3)
                    Text("ATHLETIC TELEMETRY. ENGINEERED PROGRESSION.")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(1.2)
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
                    MonoLabel(text: "18+ ONLY · DATA STAYS ON THIS DEVICE", color: MonoColor.secondary)
                }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
    }

    private var cornerBrackets: some View {
        VStack {
            HStack {
                bracket(top: true, left: true)
                Spacer()
                bracket(top: true, left: false)
            }
            Spacer()
            HStack {
                bracket(top: false, left: true)
                Spacer()
                bracket(top: false, left: false)
            }
        }
        .padding(MonoSpacing.s12)
        .allowsHitTesting(false)
    }

    private func bracket(top: Bool, left: Bool) -> some View {
        Rectangle()
            .fill(Color.clear)
            .frame(width: 18, height: 18)
            .overlay(alignment: top ? .top : .bottom) {
                Rectangle().fill(MonoColor.primary.opacity(0.45)).frame(height: 1.5)
            }
            .overlay(alignment: left ? .leading : .trailing) {
                Rectangle().fill(MonoColor.primary.opacity(0.45)).frame(width: 1.5)
            }
    }
}

/// Step 1 (`start_your_profile_voltage`): athlete display name + DOB with 18+ age gate (D-24).
struct ProfileStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    @State private var showDatePicker = false

    var body: some View {
        StepShell(index: 1, title: "", next: "Continue →", enabled: draft.isAdult, action: next) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text("WELCOME TO\nMONOLITH")
                    .font(MonoFont.display(MonoTypeSize.display1))
                    .foregroundStyle(MonoColor.primary)
                HStack(spacing: 0) {
                    Text("START YOUR PROFILE")
                        .font(MonoFont.display(MonoTypeSize.display3))
                        .foregroundStyle(MonoColor.textPrimary)
                    Text(".")
                        .font(MonoFont.display(MonoTypeSize.display3))
                        .foregroundStyle(MonoColor.primary)
                }
            }
            .padding(.bottom, MonoSpacing.s8)

            underlinedRow(label: "NAME", placeholder: "[ FIRST ]", text: $draft.displayName)

            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                Button { showDatePicker.toggle() } label: {
                    HStack {
                        MonoLabel(text: "DATE OF BIRTH", color: MonoColor.primary)
                        Spacer()
                        Text(OnboardingFormatting.dobDisplay(draft.dob))
                            .font(MonoFont.mono(MonoTypeSize.body))
                            .foregroundStyle(draft.isAdult ? MonoColor.textPrimary : MonoColor.tertiary)
                    }
                    .padding(.vertical, MonoSpacing.s12)
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(showDatePicker ? MonoColor.primary : MonoColor.outlineGhost)
                            .frame(height: showDatePicker ? 2 : 1)
                    }
                }
                .buttonStyle(.plain)

                if showDatePicker {
                    DatePicker("", selection: $draft.dob, in: ...Date.now, displayedComponents: .date)
                        .labelsHidden()
                        .datePickerStyle(.wheel)
                        .colorScheme(.dark)
                        .frame(maxWidth: .infinity)
                        .background(MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
            }

            if !draft.isAdult {
                Text("MONOLITH IS FOR ATHLETES 18 AND OVER. ADJUST DATE OF BIRTH TO CONTINUE.")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.tertiary)
                    .padding(MonoSpacing.s12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(MonoColor.surfaceContainer)
                    .overlay(alignment: .leading) { Rectangle().fill(MonoColor.tertiary).frame(width: 2) }
            }

            MonoLabel(text: "ON-DEVICE PROFILE · ACCOUNTS ARRIVE IN M7", color: MonoColor.secondary)
                .padding(.top, MonoSpacing.s8)
        }
    }

    private func underlinedRow(label: String, placeholder: String, text: Binding<String>) -> some View {
        HStack(spacing: MonoSpacing.s12) {
            MonoLabel(text: label, color: MonoColor.primary)
                .frame(width: 96, alignment: .leading)
            TextField(
                "",
                text: text,
                prompt: Text(placeholder).font(MonoFont.mono(MonoTypeSize.body)).foregroundStyle(MonoColor.secondary)
            )
            .font(MonoFont.mono(MonoTypeSize.body))
            .foregroundStyle(MonoColor.textPrimary)
        }
        .padding(.vertical, MonoSpacing.s12)
        .overlay(alignment: .bottom) {
            Rectangle().fill(text.wrappedValue.isEmpty ? MonoColor.outlineGhost : MonoColor.primary).frame(height: 1)
        }
    }
}
