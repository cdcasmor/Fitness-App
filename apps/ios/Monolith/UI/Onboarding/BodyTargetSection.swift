import DesignSystem
import SwiftUI

/// "Do you have a target?" (owner, 22 Dec; D-74). A target weight and/or body fat sets the goal and pace;
/// otherwise the lifter picks a general goal below. Used by onboarding and Profile › Body goal.
struct BodyTargetSection: View {
    @Bindable var draft: OnboardingDraft

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            OnboardingAccentHeader(title: "DO YOU HAVE A TARGET?")
            Picker("Target", selection: $draft.hasTarget) {
                Text("Yes, a target").tag(true)
                Text("No, a general goal").tag(false)
            }
            .pickerStyle(.segmented)
            .onChange(of: draft.hasTarget) { _, has in if has { draft.followTarget() } }

            if draft.hasTarget {
                BodyNumberField(label: "Target weight", unit: "KG", value: $draft.targetWeightKg, range: 30...250)
                BodyNumberField(label: "Target body fat", unit: "%", value: $draft.targetBfPct, range: 3...50)
                if draft.targetWeightKg == nil, draft.targetBfPct != nil {
                    BodyNumberField(label: "Body fat today", unit: "%", value: $draft.currentBfPct, range: 3...60)
                }
                resolutionCard
            }
        }
        .onChange(of: draft.targetWeightKg) { _, _ in draft.followTarget() }
        .onChange(of: draft.targetBfPct) { _, _ in draft.followTarget() }
        .onChange(of: draft.currentBfPct) { _, _ in draft.followTarget() }
    }

    @ViewBuilder private var resolutionCard: some View {
        if let r = draft.targetResolution {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(headline(r)).font(MonoFont.body()).fontWeight(.semibold).foregroundStyle(MonoColor.primary)
                Text(r.reason).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if draft.targetWeightKg == nil {
                    Text("At today's lean mass that body fat is about \(Format.kg(r.targetKg)) kg.")
                        .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                }
            }
            .padding(MonoSpacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        } else {
            Text("Enter a target weight, or a body-fat target with today's body fat.")
                .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
        }
    }

    private func headline(_ r: GoalFromTarget.Resolution) -> String {
        let pace = r.ratePctBw == 0 ? "hold weight" : String(format: "%+.2g%% a week", r.ratePctBw)
        let eta = r.weeks.map { " · about \($0) weeks" } ?? ""
        return "\(r.goal.label) · \(pace)\(eta)"
    }
}
