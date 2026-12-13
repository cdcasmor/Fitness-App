import DesignSystem
import SwiftData
import SwiftUI

/// F-01 onboarding: a navigation stack, so every step has a working back button.
struct OnboardingView: View {
    @State private var draft = OnboardingDraft()
    @State private var path: [OnboardingStep] = []

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeStep { path.append(.profile) }
                .navigationDestination(for: OnboardingStep.self) { step in
                    Group {
                        switch step {
                        case .profile: ProfileStep(draft: draft) { path.append(.body) }
                        case .body: BodyStep(draft: draft) { path.append(.goal) }
                        case .goal: GoalStep(draft: draft) { path.append(.athlete) }
                        case .athlete: AthleteStep(draft: draft) { path.append(.equipment) }
                        case .equipment: EquipmentStep(draft: draft) { path.append(.timezone) }
                        case .timezone: StepShell(index: 6, title: "", next: "Continue", enabled: true,
                                                  action: { path.append(.review) }) {
                                TimeZoneStep(timezoneId: $draft.timezoneId)
                            }
                        case .review: ReviewStep(draft: draft)
                        }
                    }
                    .navigationBarBackButtonHidden(false)
                }
        }
        .tint(MonoColor.primary)
    }
}

/// Common frame for a step: progress, title, scrollable content, primary button.
struct StepShell<Content: View>: View {
    let index: Int
    let title: String
    let next: String
    let enabled: Bool
    let action: () -> Void
    @ViewBuilder let content: Content
    static var total: Int { 7 }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            MonoLabel(text: "ATHLETE CONFIG // STEP \(index) OF \(Self.total)", color: MonoColor.primary)
            ProgressView(value: Double(index), total: Double(Self.total)).tint(MonoColor.primary)
            if !title.isEmpty { MonoHeading(text: title) }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s12) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            PrimaryButton(title: next, enabled: enabled, action: action)
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}

struct WelcomeStep: View {
    let onStart: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            Spacer()
            Text("MONOLITH").font(MonoFont.display(MonoTypeSize.display1)).foregroundStyle(MonoColor.primary)
            MonoLabel(text: "ATHLETIC TELEMETRY. ENGINEERED PROGRESSION.")
            Text("Answer a few questions and MONOLITH builds your first 6-week block. Every number after that comes from how you actually train.")
                .font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
            Spacer()
            PrimaryButton(title: "Start your profile", action: onStart)
            MonoLabel(text: "Must be 18 or older. Your data stays on this phone for now.")
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
    }
}

/// Labelled text field in the design system.
struct MonoField: View {
    let label: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: label)
            TextField("", text: $text)
                .keyboardType(keyboard)
                .font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                .padding(MonoSpacing.s12).background(MonoColor.surfaceLow)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        }
    }
}
