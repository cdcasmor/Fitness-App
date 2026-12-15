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
            OnboardingAccentHeader(title: "BODY GOAL (NUTRITION & WEIGHT)")
            VStack(spacing: MonoSpacing.s8) {
                ForEach(BodyGoal.allCases, id: \.self) { bg in
                    let active = draft.bodyGoal == bg
                    Button {
                        draft.bodyGoal = bg
                        draft.weeklyRatePctBw = bg.defaultRatePctBw
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bg.label).font(MonoFont.body()).fontWeight(.semibold)
                                    .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                                Text(bg.blurb).font(MonoFont.body(MonoTypeSize.label2))
                                    .foregroundStyle(MonoColor.secondary)
                            }
                            Spacer()
                            if active { Image(systemName: "checkmark").foregroundStyle(MonoColor.primary) }
                        }
                        .padding(MonoSpacing.s12)
                        .background(active ? MonoColor.surfaceContainer : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        .overlay(alignment: .leading) {
                            if active { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            if draft.bodyGoal != .maintain {
                OnboardingAccentHeader(title: "TARGET PACE (% BODY WEIGHT / WEEK)")
                HStack(spacing: MonoSpacing.s8) {
                    ForEach(draft.bodyGoal.ratePresetsPctBw, id: \.self) { rate in
                        let active = abs(draft.weeklyRatePctBw - rate) < 0.01
                        Button { draft.weeklyRatePctBw = rate } label: {
                            Text(rateLabel(rate))
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .frame(maxWidth: .infinity, minHeight: 42)
                                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                                .background(active ? MonoColor.primary : MonoColor.surfaceLow, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            ForEach(tdee.safeguards) { guardItem in
                HStack(alignment: .top, spacing: MonoSpacing.s8) {
                    Image(systemName: guardItem.severity == .block ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(guardItem.severity == .block ? Color.red : MonoColor.primary)
                    Text(guardItem.message)
                        .font(MonoFont.body(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.textPrimary)
                }
                .padding(MonoSpacing.s12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(alignment: .leading) {
                    Rectangle().fill(guardItem.severity == .block ? Color.red : MonoColor.primary).frame(width: 2)
                }
            }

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

    private func rateLabel(_ rate: Double) -> String {
        if abs(rate) < 0.01 { return "0%" }
        return String(format: "%+.2g%%", rate)
    }
}
