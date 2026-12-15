import DesignSystem
import SwiftData
import SwiftUI

/// F-01 + U2 onboarding: streamlined 4-step flow with Google metadata prefill,
/// progress bar + native glass back button on every step, and deterministic TDEE safeguards.
struct OnboardingView: View {
    @State private var draft = OnboardingDraft()
    @State private var path: [OnboardingStep] = []

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeStep { path.append(.profile) }
                .navigationDestination(for: OnboardingStep.self) { step in
                    Group {
                        switch step {
                        case .profile: ProfileStep(draft: draft) { path.append(.goals) }
                        case .goals: GoalStep(draft: draft) { path.append(.training) }
                        case .training: AthleteStep(draft: draft) { path.append(.review) }
                        case .review: ReviewStep(draft: draft)
                        }
                    }
                    .navigationBarBackButtonHidden(false)
                }
        }
        .tint(MonoColor.primary)
        .onAppear { draft.prefill(from: AuthManager.shared.session) }
    }
}

/// Common onboarding step shell: progress bar + native back button + pinned primary CTA.
struct StepShell<Content: View>: View {
    let index: Int
    let title: String
    let next: String
    let enabled: Bool
    let action: () -> Void
    @ViewBuilder let content: Content
    static var total: Int { 4 }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack {
                    Text("MONOLITH")
                        .font(MonoFont.display(MonoTypeSize.title))
                        .foregroundStyle(MonoColor.primary)
                    Spacer()
                    Text("STEP \(index) OF \(Self.total)")
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.secondary)
                }
                ProgressView(value: Double(index), total: Double(Self.total))
                    .tint(MonoColor.primary)
                    .background(MonoColor.surfaceHighest, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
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
                .padding(MonoSpacing.s12).background(MonoColor.surfaceHigh, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                .overlay(alignment: .bottom) {
                    if focused { Rectangle().fill(MonoColor.primary).frame(height: 2) }
                }
        }
    }
}
