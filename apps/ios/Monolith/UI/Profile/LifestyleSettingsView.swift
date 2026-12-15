import DesignSystem
import SwiftUI

/// R4-4: non-goal onboarding inputs (activity, steps, limitations) are editable here.
/// Goal-related inputs change through Library → Change my program (D-38).
struct LifestyleSettingsView: View {
    @Bindable var profile: Profile
    @State private var stepsText = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: "Job / daily activity", color: MonoColor.secondary)
                ForEach(JobActivity.allCases, id: \.self) { job in
                    ChoiceTile(title: job.label, selected: profile.activityJob == job) { profile.activityJob = job }
                }
                MonoField(label: "AVERAGE DAILY STEPS", text: $stepsText, keyboard: .numberPad)
                    .onChange(of: stepsText) { _, v in
                        if let n = Int(v.filter(\.isNumber)) { profile.dailySteps = min(60000, n) }
                    }
                MonoLabel(text: "Injuries or limitations", color: MonoColor.secondary)
                TextField("e.g. avoid overhead pressing (left shoulder)", text: $profile.limitations, axis: .vertical)
                    .lineLimit(2...4).font(MonoFont.body())
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                TargetsRecalcBanner(profile: profile)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .navigationTitle("Lifestyle & activity")
        .onAppear { stepsText = String(profile.dailySteps) }
    }
}

/// R4-4: when TDEE inputs change, offer to recalculate nutrition targets (user confirms).
struct TargetsRecalcBanner: View {
    @Bindable var profile: Profile

    private var result: TdeeResult { TdeeCalculator.calculate(profile.tdeeInput) }
    private var differs: Bool {
        profile.weightKg > 0 && profile.heightCm > 0 && abs(result.targetKcal - profile.kcalTarget) >= 50
    }

    var body: some View {
        if differs {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                Text("Your inputs changed. New suggested target: \(result.targetKcal) kcal · P \(result.proteinG) g · C \(result.carbsG) g · F \(result.fatG) g.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                PrimaryButton(title: "Update nutrition targets", enabled: !result.hasBlocker) {
                    profile.kcalTarget = result.targetKcal
                    profile.proteinTargetG = result.proteinG
                    profile.carbsTargetG = result.carbsG
                    profile.fatTargetG = result.fatG
                }
            }
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
