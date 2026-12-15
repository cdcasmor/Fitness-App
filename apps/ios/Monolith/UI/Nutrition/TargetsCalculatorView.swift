import DesignSystem
import SwiftUI

extension Profile {
    /// U3: deterministic TDEE input built from the saved profile (cardio included, C1).
    var tdeeInput: TdeeInput {
        TdeeInput(
            weightKg: weightKg, heightCm: heightCm, ageYears: ageYears, sex: sex,
            jobActivity: activityJob, dailySteps: dailySteps,
            trainingDaysPerWeek: daysPerWeek, sessionLengthMin: sessionLengthMin, experience: experience,
            bodyGoal: bodyGoal, weeklyRatePctBw: weeklyRatePctBw,
            cardioMinutesPerWeek: CardioPlanner.weeklyMinutes(goal: bodyGoal, experience: experience)
        )
    }
}

/// U3: "Calculate for me" — formula sets every number; the sparkle line only explains them.
struct TargetsCalculatorView: View {
    @Bindable var profile: Profile
    let onApply: () -> Void

    private var hasBasics: Bool { profile.weightKg > 0 && profile.heightCm > 0 }
    private var result: TdeeResult { TdeeCalculator.calculate(profile.tdeeInput) }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            if !hasBasics {
                Text("Add your weight and height in Profile → Athlete & biometrics first, then come back.")
                    .font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
            } else {
                inputsSummary
                targetsGrid
                ForEach(result.safeguards) { g in
                    Label(g.message, systemImage: g.severity == .block ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(g.severity == .block ? Color.red.opacity(0.9) : Color.orange)
                }
                Label {
                    Text("Maintenance ≈ \(result.tdeeKcal) kcal (Mifflin-St Jeor × your activity, training and cardio). Your goal adjusts it to \(result.targetKcal) kcal; protein is set first, then fat, carbs fill the rest.")
                        .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                } icon: { Image(systemName: "sparkle").foregroundStyle(MonoColor.primary) }
                PrimaryButton(title: "Use these targets", enabled: !result.hasBlocker) {
                    profile.kcalTarget = result.targetKcal
                    profile.proteinTargetG = result.proteinG
                    profile.carbsTargetG = result.carbsG
                    profile.fatTargetG = result.fatG
                    onApply()
                }
            }
        }
    }

    private var inputsSummary: some View {
        let i = profile.tdeeInput
        let lines = [
            "\(Int(i.weightKg)) kg · \(Int(i.heightCm)) cm · \(i.ageYears) yrs",
            "Goal: \(i.bodyGoal.label) · \(String(format: "%+.2f", i.weeklyRatePctBw))% BW/week",
            "\(i.trainingDaysPerWeek) sessions × \(i.sessionLengthMin) min · \(i.dailySteps) steps/day",
            "Cardio: \(i.cardioMinutesPerWeek) min/week",
        ]
        return VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: "Based on", color: MonoColor.secondary)
            ForEach(lines, id: \.self) { Text($0).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary) }
        }
    }

    private var targetsGrid: some View {
        HStack(spacing: MonoSpacing.s8) {
            cell("KCAL", result.targetKcal)
            cell("PROTEIN", result.proteinG, "g")
            cell("CARBS", result.carbsG, "g")
            cell("FAT", result.fatG, "g")
        }
    }

    private func cell(_ title: String, _ value: Int, _ unit: String = "") -> some View {
        VStack(spacing: MonoSpacing.s4) {
            Text("\(value)\(unit)").font(MonoFont.display(MonoTypeSize.title)).foregroundStyle(MonoColor.primary)
            MonoLabel(text: title, color: MonoColor.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, MonoSpacing.s12).background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
