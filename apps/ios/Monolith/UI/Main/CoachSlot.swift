import DesignSystem
import SwiftData
import SwiftUI

/// Today's Coach slot (D-64): one card, the most important item first, "1 of 3" to step through the rest.
struct CoachSlot: View {
    @Bindable var profile: Profile
    let logs: [WorkoutLog]
    @Query private var programs: [TrainingProgram]
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var food: [FoodEntry]
    @State private var index = 0
    @State private var refresh = 0

    var body: some View {
        let items = feed
        if !items.isEmpty {
            let i = min(index, items.count - 1)
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack {
                    MonoLabel(text: "Coach", color: MonoColor.secondary)
                    Spacer()
                    if items.count > 1 {
                        pagerButton("chevron.left", enabled: i > 0) { index = i - 1 }
                        Text("\(i + 1) of \(items.count)").font(MonoFont.tinyData()).foregroundStyle(MonoColor.secondary)
                        pagerButton("chevron.right", enabled: i < items.count - 1) { index = i + 1 }
                    }
                }
                CoachItemView(item: items[i], profile: profile, logs: logs, planned: currentWeek) { refresh += 1 }
                    .id(items[i].id)
            }
            .animation(.easeOut(duration: 0.16), value: index)
        }
    }

    private func pagerButton(_ symbol: String, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold)).frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .foregroundStyle(enabled ? MonoColor.textPrimary : MonoColor.secondary.opacity(0.4))
        }
        .buttonStyle(.plain).disabled(!enabled)
        .accessibilityLabel(symbol == "chevron.left" ? "Previous coach item" : "Next coach item")
    }

    private var currentWeek: [PlannedExercise] { planned.filter { $0.weekNumber == profile.week } }

    private var feed: [CoachFeed.Item] {
        _ = refresh
        let records = logs.map { HistoryMetrics.SessionRecord(log: $0) }
        let cal = NutritionDays.calendar(profile.timeZone)
        var kcal: [Date: Int] = [:], protein: [Date: Double] = [:]
        for e in food where e.waterMl == 0 {
            kcal[cal.startOfDay(for: e.loggedAt), default: 0] += e.kcal
            protein[cal.startOfDay(for: e.loggedAt), default: 0] += e.proteinG
        }
        let weights = BodyLogStore.shared.entries().compactMap { e in e.weightKg.map { (e.date, $0) } }
        let lookup = StrengthProgress.catalogLookup
        let goal = Double(profile.proteinTargetG) * 0.9
        return CoachFeed.items(
            rule: programs.first.map { CoachingRules.evaluate(CoachingSignals.inputs(profile: profile, program: $0, logs: logs)) != nil } ?? false,
            calories: AdaptiveCalories.suggest(weights: weights, intake: kcal.map { ($0.key, $0.value) },
                                               currentTarget: profile.kcalTarget, ratePctBw: profile.weeklyRatePctBw),
            stalls: Plateau.stalls(records: records, programIds: Set(currentWeek.map(\.exerciseId)), lookup: lookup),
            milestones: Milestones.all(workoutDates: logs.map(\.startedAt), records: records, lookup: lookup,
                                       weekStreak: 0, proteinStreakDays: 0),
            patterns: PersonalPatterns.insights(
                records: records, calendar: cal,
                sleepHours: { DailySignalStore.shared.day($0)?.sleepMinutes.map { $0 / 60 } },
                proteinHit: { day in profile.proteinTargetG > 0 && kcal[day] != nil ? (protein[day] ?? 0) >= goal : nil }),
            hidden: { CoachFeed.isHidden($0) })
    }
}
