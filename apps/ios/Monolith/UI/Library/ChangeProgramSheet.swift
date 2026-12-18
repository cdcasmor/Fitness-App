import DesignSystem
import SwiftData
import SwiftUI

/// R4-2 / D-38: re-run the goal-related onboarding steps (prefilled) and replace the active program.
struct ChangeProgramSheet: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var draft = OnboardingDraft()
    @State private var path: [OnboardingStep] = []
    @State private var confirmReplace = false
    @State private var working = false
    @State private var note: String?

    var body: some View {
        NavigationStack(path: $path) {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoHeading(text: "Change my program", size: MonoTypeSize.display3)
                Text("Update your goals, training days, session length and equipment. MONOLITH builds a new program; your workout history, personal bests and nutrition logs stay.")
                    .font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
                Spacer()
                PrimaryButton(title: "Start") { path.append(.goals) }
                SecondaryButton(title: "Cancel") { dismiss() }
            }
            .padding(MonoSpacing.s24)
            .monoScreen()
            .navigationDestination(for: OnboardingStep.self) { step in
                switch step {
                case .goals: GoalStep(draft: draft) { path.append(.training) }
                case .training: AthleteStep(draft: draft) { confirmReplace = true }
                default: EmptyView()
                }
            }
        }
        .onAppear { draft = OnboardingDraft.from(profile: profile) }
        .confirmationDialog("Replace your current program?", isPresented: $confirmReplace, titleVisibility: .visible) {
            Button("Replace program", role: .destructive) { Task { await replace() } }
        } message: {
            Text(ProgramGenerator.trainedToday(profile: profile, in: context)
                 ? "Your new program starts at week 1, with today's workout counted as its first session. History and personal bests are kept."
                 : "Your week counter restarts at week 1. History and personal bests are kept.")
        }
        .overlay {
            if working {
                ProgressView("Building your new program…").tint(MonoColor.primary)
                    .padding(MonoSpacing.s24).background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .alert("Program updated", isPresented: Binding(get: { note != nil }, set: { if !$0 { note = nil; dismiss() } })) {
            Button("OK") { note = nil; dismiss(); ProgramPreviewSheet.reopenAfterSheetCloses() }
        } message: { Text(note ?? "") }
    }

    private func replace() async {
        working = true
        let status = await ProgramGenerator.replaceProgram(with: draft, profile: profile, in: context)
        working = false
        note = status ?? "Your new \(draft.days)-day \(draft.goal.label.lowercased()) program is ready."
    }
}
