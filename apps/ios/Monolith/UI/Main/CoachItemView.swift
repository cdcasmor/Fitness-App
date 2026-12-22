import DesignSystem
import SwiftUI

/// One Coach item: same card anatomy for all (label · headline · reason · actions).
struct CoachItemView: View {
    let item: CoachFeed.Item
    @Bindable var profile: Profile
    let logs: [WorkoutLog]
    let planned: [PlannedExercise]
    let onChange: () -> Void
    @State private var note: String?
    @State private var sharing = false

    var body: some View {
        switch item {
        case .rule:
            CoachSuggestionCard(profile: profile, logs: logs)
        case .calories(let s):
            card(label: "Calories", title: "Adjust to \(s.suggestedTarget) kcal?",
                 reason: "Your weight is moving \(pct(s.actualPctPerWeek)) a week against a plan of \(pct(s.plannedPctPerWeek)). From your logs, you burn about \(s.estimatedBurn) kcal a day.") {
                actions(primary: "Apply", { applyCalories(s) }, hideDays: 7)
            }
        case .plateau(let stall):
            card(label: "Plateau", title: "\(stall.name) has stalled",
                 reason: "No estimated-1RM gain in your last 3 sessions. Options: swap to a variation, take a lighter week, or try a different rep range.") {
                HStack(spacing: MonoSpacing.s8) {
                    if let ex = ExerciseCatalog.exercise(stall.exerciseId) {
                        NavigationLink {
                            ExerciseDetailView(exercise: ex, planned: planned.first { $0.exerciseId == stall.exerciseId },
                                               owned: profile.ownedEquipment)
                        } label: { pill("See swaps", primary: true) }
                        .buttonStyle(.plain)
                    }
                    Button { CoachFeed.hide(item.id, days: 7); onChange() } label: { pill("Not now", primary: false) }
                        .buttonStyle(.plain)
                }
            }
        case .milestone(let m):
            card(label: "Milestone", title: m.title, reason: m.detail) {
                actions(primary: "Share", { sharing = true }, hideDays: 3650, secondary: "Nice")
            }
            .sheet(isPresented: $sharing) {
                let shareCard = WorkoutShareCard(title: m.title, date: m.achievedAt ?? .now, stats: [("Milestone", m.detail)])
                VStack(spacing: MonoSpacing.s16) {
                    shareCard.scaleEffect(0.5).frame(width: 270, height: 480)
                    ShareWorkoutButton(card: shareCard)
                }
                .padding(MonoSpacing.s16).monoScreen()
            }
        case .pattern(let p):
            card(label: "Your pattern", title: p.id == "sleep" ? "Sleep and your lifts" : "Protein and your lifts", reason: p.text) {
                actions(primary: nil, {}, hideDays: 30, secondary: "Got it")
            }
        }
    }

    private func applyCalories(_ s: AdaptiveCalories.Suggestion) {
        let tier = Entitlements.cached
        guard case .allowed = BodyGoalChangePolicy.decision(tier: tier, history: BodyGoalChangePolicy.history(), now: .now) else {
            note = "You've used this month's target change. You can still set targets by hand in Fuel › Targets."
            return
        }
        profile.carbsTargetG = AdaptiveCalories.macros(for: s.suggestedTarget, current: profile.kcalTarget, carbsG: profile.carbsTargetG)
        profile.kcalTarget = s.suggestedTarget
        profile.updatedAt = .now
        BodyGoalChangePolicy.record()
        CoachFeed.hide(item.id, days: 14)
        note = "Target set to \(s.suggestedTarget) kcal. Carbs took the difference; protein and fat stay."
    }

    private func card<A: View>(label: String, title: String, reason: String, @ViewBuilder actions: () -> A) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: label, color: MonoColor.primary)
            Text(title).font(MonoFont.display(MonoTypeSize.title)).foregroundStyle(MonoColor.textPrimary)
            Text(note ?? reason).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if note == nil { actions() } else {
                Button { note = nil; onChange() } label: { pill("OK", primary: false) }.buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }

    private func actions(primary: String?, _ action: @escaping () -> Void, hideDays: Double, secondary: String = "Not now") -> some View {
        HStack(spacing: MonoSpacing.s8) {
            if let primary { Button(action: action) { pill(primary, primary: true) }.buttonStyle(.plain) }
            Button { CoachFeed.hide(item.id, days: hideDays); onChange() } label: { pill(secondary, primary: false) }
                .buttonStyle(.plain)
        }
    }

    private func pill(_ text: String, primary: Bool) -> some View {
        Text(text)
            .font(MonoFont.label(MonoTypeSize.body))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(primary ? MonoColor.onPrimary : MonoColor.textPrimary)
            .background(primary ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
    }

    private func pct(_ v: Double) -> String { String(format: "%+.2g%%", v) }
}
