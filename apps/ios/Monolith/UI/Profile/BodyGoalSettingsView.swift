import DesignSystem
import SwiftUI

/// Profile › Body goal (approved 18 Dec): change cut / maintain / bulk and pace after onboarding, see the new
/// nutrition targets next to the current ones, and choose whether to use them. Limited by `BodyGoalChangePolicy`.
struct BodyGoalSettingsView: View {
    @Bindable var profile: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var draft: OnboardingDraft
    @State private var tier = Entitlements.cached
    @State private var askTargets = false
    @State private var saved = false

    init(profile: Profile) {
        self.profile = profile
        _draft = State(initialValue: OnboardingDraft.from(profile: profile))
    }

    private var tdee: TdeeResult { draft.computedTdee() }
    private var goalChanged: Bool {
        draft.bodyGoal != profile.bodyGoal || abs(draft.weeklyRatePctBw - profile.weeklyRatePctBw) > 0.001
    }
    /// A new or cleared target alone (same goal and pace) saves without using a goal change (D-63).
    private var targetChanged: Bool {
        let t = BodyLogStore.shared.targets()
        return draft.hasTarget
            ? (t.weightKg != draft.targetWeightKg || t.bfPct != draft.targetBfPct)
            : (t.weightKg != nil || t.bfPct != nil)
    }
    private var changed: Bool { goalChanged || targetChanged }
    private var decision: BodyGoalChangePolicy.Decision {
        BodyGoalChangePolicy.decision(tier: tier, history: BodyGoalChangePolicy.history(), now: .now)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "Nutrition & weight", color: MonoColor.primary)
                    MonoHeading(text: "Body goal", size: MonoTypeSize.display2)
                }
                BodyGoalPicker(draft: draft)
                ProgramCard(title: "Daily targets") { comparison }
                allowanceNote
            }
            .padding(MonoSpacing.s16)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(title: saved ? "Saved" : "Save body goal") {
                if goalChanged { askTargets = true } else { draft.saveTarget(); saved = true; dismiss() }
            }
                .disabled(!changed || tdee.hasBlocker || (isBlocked && goalChanged) || saved)
                .padding(MonoSpacing.s16).background(MonoColor.bgBase)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .task { tier = await Entitlements.refresh() }
        // A target that points elsewhere than the saved goal shows up here as a change to save (D-74).
        .onAppear { draft.followTarget() }
        .confirmationDialog("Use the new daily targets?", isPresented: Binding(get: { askTargets && goalChanged }, set: { askTargets = $0 }), titleVisibility: .visible) {
            Button("Update targets to \(tdee.targetKcal) kcal") { save(updateTargets: true) }
            Button("Keep my current targets") { save(updateTargets: false) }
        } message: {
            Text("Your goal changes either way. Targets you set by hand are only replaced if you choose to.")
        }
    }

    private var isBlocked: Bool { if case .blocked = decision { true } else { false } }

    private var comparison: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            line("Calories", profile.kcalTarget, tdee.targetKcal, "kcal")
            line("Protein", profile.proteinTargetG, tdee.proteinG, "g")
            line("Carbs", profile.carbsTargetG, tdee.carbsG, "g")
            line("Fat", profile.fatTargetG, tdee.fatG, "g")
        }
    }

    private func line(_ name: String, _ now: Int, _ new: Int, _ unit: String) -> some View {
        HStack {
            Text(name).foregroundStyle(MonoColor.textPrimary)
            Spacer()
            Text(now == new ? "\(now) \(unit)" : "\(now) → \(new) \(unit)")
                .foregroundStyle(now == new ? MonoColor.secondary : MonoColor.primary)
        }
        .font(MonoFont.mono(MonoTypeSize.label1))
    }

    @ViewBuilder private var allowanceNote: some View {
        let text: String = switch decision {
        case .allowed(remaining: nil): "Change it whenever you need to."
        case .allowed(remaining: let left?):
            tier == .free
                ? "Free plan: one change every 30 days\(left == 0 ? " (this one)" : ""). Premium allows more."
                : "\(left + 1) change\(left == 0 ? "" : "s") left in the next 30 days."
        case .blocked(let next):
            "You've used this month's change. Next change from \(next.formatted(date: .abbreviated, time: .omitted))\(tier == .free ? ", or more with Premium" : ""). You can still set targets by hand in Nutrition › Targets."
        }
        Text(text).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func save(updateTargets: Bool) {
        guard case .allowed = decision else { return }
        draft.saveTarget()
        profile.bodyGoal = draft.bodyGoal
        profile.weeklyRatePctBw = draft.weeklyRatePctBw
        if updateTargets {
            profile.kcalTarget = tdee.targetKcal
            profile.proteinTargetG = tdee.proteinG
            profile.carbsTargetG = tdee.carbsG
            profile.fatTargetG = tdee.fatG
        }
        profile.updatedAt = .now
        BodyGoalChangePolicy.record()
        saved = true
        dismiss()
    }
}
