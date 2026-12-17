import DesignSystem
import SwiftData
import SwiftUI

/// D-56: one coaching suggestion at a time, with the reason. Nothing changes until Apply;
/// "Not now" silences that rule for 7 days.
struct CoachSuggestionCard: View {
    @Bindable var profile: Profile
    let logs: [WorkoutLog]
    @Query private var programs: [TrainingProgram]
    @Environment(\.modelContext) private var context
    @State private var applied: String?
    @State private var refresh = 0
    @State private var showChangeProgram = false

    private var suggestion: CoachingRules.Suggestion? {
        _ = refresh
        return CoachingRules.evaluate(CoachingSignals.inputs(profile: profile, program: programs.first, logs: logs))
    }

    var body: some View {
        if let applied {
            card {
                MonoLabel(text: "Coach", color: MonoColor.primary)
                Text(applied).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                Button("OK") { self.applied = nil; refresh += 1 }
                    .font(MonoFont.label(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
            }
        } else if let s = suggestion {
            card {
                MonoLabel(text: "Coach suggestion", color: MonoColor.primary)
                Text(s.title.uppercased())
                    .font(MonoFont.display(MonoTypeSize.title)).foregroundStyle(MonoColor.textPrimary)
                Text(s.reason).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                HStack(spacing: MonoSpacing.s8) {
                    PrimaryButton(title: "Apply") { apply(s) }
                    Button { CoachingState.snooze(s.rule); refresh += 1 } label: {
                        Text("Not now")
                            .font(MonoFont.label(MonoTypeSize.body))
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .foregroundStyle(MonoColor.textPrimary)
                            .background(MonoColor.surfaceContainer, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .sheet(isPresented: $showChangeProgram) { ChangeProgramSheet(profile: profile) }
        }
    }

    private func apply(_ s: CoachingRules.Suggestion) {
        CoachingState.snooze(s.rule)
        if s.action == .fewerDays { showChangeProgram = true; return }
        guard let program = programs.first else { return }
        applied = CoachingApply.apply(s.action, profile: profile, program: program, in: context)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MonoSpacing.s16)
            .monoGlassTile()
    }
}

/// Shown on the workout summary while an accepted C5 walk is open; counts down per session.
struct CoachWalkNote: View {
    @State private var remaining = UserDefaults.standard.integer(forKey: CoachingState.walksKey)

    var body: some View {
        if remaining > 0 {
            Label("Coach: finish with an easy 10-minute walk (\(remaining) left).", systemImage: "figure.walk")
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.textPrimary)
                .padding(MonoSpacing.s12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .onAppear { UserDefaults.standard.set(remaining - 1, forKey: CoachingState.walksKey) }
        }
    }
}
