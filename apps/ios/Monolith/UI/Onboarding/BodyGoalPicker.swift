import DesignSystem
import SwiftUI

/// Body goal (cut / recomp / … / maintain) + weekly pace with live TDEE safeguards. Used by onboarding step 2
/// and by Profile › Body goal, so both pick the same way.
struct BodyGoalPicker: View {
    @Bindable var draft: OnboardingDraft

    private var tdee: TdeeResult { draft.computedTdee() }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            BodyTargetSection(draft: draft)
            if !draft.hasTarget {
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
            }

            if draft.bodyGoal != .maintain {
                OnboardingAccentHeader(title: "TARGET PACE (% BODY WEIGHT / WEEK)")
                HStack(spacing: MonoSpacing.s8) {
                    ForEach(draft.bodyGoal.ratePresetsPctBw, id: \.self) { rate in
                        let active = abs(draft.weeklyRatePctBw - rate) < 0.01
                        Button { draft.weeklyRatePctBw = rate; draft.followTarget() } label: {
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
                        .foregroundStyle(guardItem.severity == .block ? MonoColor.statusOver : MonoColor.primary)
                    Text(guardItem.message)
                        .font(MonoFont.body(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.textPrimary)
                }
                .padding(MonoSpacing.s12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(alignment: .leading) {
                    Rectangle().fill(guardItem.severity == .block ? MonoColor.statusOver : MonoColor.primary).frame(width: 2)
                }
            }
        }
    }

    private func rateLabel(_ rate: Double) -> String {
        if abs(rate) < 0.01 { return "0%" }
        return String(format: "%+.2g%%", rate)
    }
}
