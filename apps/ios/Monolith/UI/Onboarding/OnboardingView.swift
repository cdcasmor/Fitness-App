import DesignSystem
import SwiftData
import SwiftUI

/// F-01 onboarding: NavigationStack preserving native iOS glass back navigation across all steps.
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
                        case .timezone:
                            StepShell(index: 6, title: "", next: "Continue →", enabled: true,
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

/// Common Stitch step shell: segmented lime step bar, scrollable content, pinned flat-lime CTA.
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
            HStack {
                Text("MONOLITH")
                    .font(MonoFont.display(MonoTypeSize.title))
                    .foregroundStyle(MonoColor.primary)
                Spacer()
                VStack(alignment: .trailing, spacing: MonoSpacing.s4) {
                    Text(String(format: "STEP %02d / %02d", index, Self.total))
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.secondary)
                    HStack(spacing: MonoSpacing.s4) {
                        ForEach(1...Self.total, id: \.self) { step in
                            Rectangle()
                                .fill(step <= index ? MonoColor.primary : MonoColor.surfaceHighest)
                                .frame(width: 14, height: 3)
                        }
                    }
                }
            }

            if !title.isEmpty { MonoHeading(text: title, size: MonoTypeSize.display2) }

            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s12) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            PrimaryButton(title: next, enabled: enabled, action: action)
        }
        .padding(MonoSpacing.s16)
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}

/// Labelled text field in the design system (used by Onboarding & Profile edit forms).
struct MonoField: View {
    let label: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: label)
            TextField("", text: $text)
                .focused($focused)
                .keyboardType(keyboard)
                .font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                .padding(MonoSpacing.s12).background(MonoColor.surfaceHigh)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                .overlay(alignment: .bottom) {
                    if focused { Rectangle().fill(MonoColor.primary).frame(height: 2) }
                }
        }
    }
}
