import DesignSystem
import SwiftUI

/// Step 2 (U2): Body goal + weekly rate (%BW/wk) with live TDEE safeguards,
/// kept cleanly separate from the training programming goal.
struct GoalStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void

    private var tdee: TdeeResult { draft.computedTdee() }

    var body: some View {
        StepShell(index: 2, title: "Your goals", next: "Continue →", enabled: !tdee.hasBlocker, action: next) {
            BodyGoalPicker(draft: draft)

            OnboardingAccentHeader(title: "TRAINING PROGRAMMING GOAL")
            Text("Separate from your body goal — controls rep ranges and split structure.")
                .font(MonoFont.body(MonoTypeSize.label2))
                .foregroundStyle(MonoColor.secondary)
            VStack(spacing: MonoSpacing.s8) {
                ForEach(Goal.allCases, id: \.self) { goal in
                    let selected = draft.goal == goal
                    Button { draft.goal = goal } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.label).font(MonoFont.mono(MonoTypeSize.label1))
                                    .foregroundStyle(selected ? MonoColor.primary : MonoColor.textPrimary)
                                Text(goal.blurb).font(MonoFont.body(MonoTypeSize.label2))
                                    .foregroundStyle(MonoColor.secondary)
                            }
                            Spacer()
                            if selected { Image(systemName: "checkmark").foregroundStyle(MonoColor.primary) }
                        }
                        .padding(MonoSpacing.s12)
                        .background(selected ? MonoColor.surfaceContainer : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        .overlay(alignment: .leading) {
                            if selected { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            OnboardingAccentHeader(title: "OTHER GOAL (OPTIONAL)")
            TextField("Describe it, e.g. run a half marathon in May while keeping strength",
                      text: $draft.customGoalText, axis: .vertical)
                .lineLimit(2...4)
                .font(MonoFont.body())
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .onChange(of: draft.customGoalText) { _, v in if v.count > 300 { draft.customGoalText = String(v.prefix(300)) } }
        }
    }

}
