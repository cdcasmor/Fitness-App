import DesignSystem
import SwiftData
import SwiftUI

/// "Today | This week" pill toggle used on Nutrition and the dashboard (owner, 16 Dec).
struct DayWeekToggle: View {
    @Binding var weekly: Bool
    var first = "Today"
    var second = "This week"

    var body: some View {
        HStack(spacing: MonoSpacing.s4) {
            pill(first, active: !weekly) { weekly = false }
            pill(second, active: weekly) { weekly = true }
        }
        .padding(3)
        .background(MonoColor.surfaceContainer, in: Capsule())
    }

    private func pill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(MonoFont.body(MonoTypeSize.label2))
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .padding(.horizontal, MonoSpacing.s12).padding(.vertical, 6)
                .background(active ? MonoColor.primary : Color.clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Weekly calories: Mon–Sun bars against the daily target, and ahead/behind pace.
struct FuelWeekCard: View {
    let summary: NutritionWeek.Summary
    let dailyTarget: Int

    var body: some View {
        let peak = max(dailyTarget, summary.perDay.max() ?? 0, 1)
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(summary.consumed)").font(MonoFont.display(MonoTypeSize.headline1)).foregroundStyle(MonoColor.textPrimary)
                Text("/ \(summary.weekTarget) kcal this week").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }
            HStack(alignment: .bottom, spacing: MonoSpacing.s8) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: MonoSpacing.s4) {
                        ZStack(alignment: .bottom) {
                            Capsule().fill(MonoColor.surfaceHigh).frame(height: 90)
                            Capsule().fill(onTarget(summary.perDay[i]) ? MonoColor.primary : MonoColor.primary.opacity(0.45))
                                .frame(height: max(summary.perDay[i] > 0 ? 6 : 0, 90 * CGFloat(summary.perDay[i]) / CGFloat(peak)))
                        }
                        .frame(maxWidth: .infinity)
                        Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                    }
                }
            }
            Text(summary.paceText).font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(abs(summary.pace) * 20 <= max(1, summary.targetToDate) ? MonoColor.primary : MonoColor.textPrimary)
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func onTarget(_ kcal: Int) -> Bool {
        dailyTarget > 0 && abs(kcal - dailyTarget) * 10 <= dailyTarget
    }
}

/// Water for today: progress toward a bodyweight-based goal, +250 ml / undo.
struct WaterCard: View {
    let goalMl: Int
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var entries: [FoodEntry]
    @Environment(\.modelContext) private var context

    private var todayWater: [FoodEntry] { entries.filter { Calendar.current.isDateInToday($0.loggedAt) && $0.waterMl > 0 } }
    private var drunk: Int { todayWater.reduce(0) { $0 + $1.waterMl } }

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            ZStack {
                Circle().stroke(MonoColor.surfaceHigh, lineWidth: 6)
                Circle().trim(from: 0, to: min(1, CGFloat(drunk) / CGFloat(max(1, goalMl))))
                    .stroke(MonoColor.primary, style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                Image(systemName: "drop.fill").foregroundStyle(MonoColor.primary)
            }
            .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text("Water").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                Text(String(format: "%.2f / %.2f L", Double(drunk) / 1000, Double(goalMl) / 1000))
                    .font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
            }
            Spacer()
            if let last = todayWater.first {
                Button { context.delete(last); try? context.save() } label: {
                    Image(systemName: "minus").frame(width: 36, height: 36).background(MonoColor.surfaceHigh, in: Circle())
                }.buttonStyle(.plain).foregroundStyle(MonoColor.textPrimary).accessibilityLabel("Undo last water")
            }
            Button { add() } label: {
                Text("+250 ml").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.onPrimary)
                    .padding(.horizontal, MonoSpacing.s12).frame(height: 36).background(MonoColor.primary, in: Capsule())
            }.buttonStyle(.plain)
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func add() {
        let e = FoodEntry(name: "Water", kcal: 0, proteinG: 0, carbsG: 0, fatG: 0)
        e.waterMl = 250
        context.insert(e)
        try? context.save()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

/// Dashboard "Metabolic adherence" with the same Today / This week toggle.
struct DashboardFuelSection<Today: View>: View {
    let profile: Profile
    let entries: [(Date, Int)]
    let calendar: Calendar
    let today: Today
    @State private var weekly = false

    var body: some View {
        HStack {
            Text("Metabolic adherence").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            Spacer()
            DayWeekToggle(weekly: $weekly)
        }
        if weekly {
            FuelWeekCard(summary: NutritionWeek.summary(entries: entries, dailyTarget: profile.kcalTarget, calendar: calendar),
                         dailyTarget: profile.kcalTarget)
        } else {
            today
        }
    }
}
