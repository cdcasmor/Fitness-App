import DesignSystem
import SwiftUI
import WidgetKit

struct DailyEntry: TimelineEntry {
    let date: Date
    let snapshot: DailyWidgetSnapshot?
    let today: TodayWorkoutSnapshot
}

struct DailyProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyEntry { DailyEntry(date: .now, snapshot: .placeholder, today: .placeholder) }

    func getSnapshot(in context: Context, completion: @escaping (DailyEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context)
                   : DailyEntry(date: .now, snapshot: DailyWidgetStore.load(), today: WidgetSnapshotStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyEntry>) -> Void) {
        let entry = DailyEntry(date: .now, snapshot: DailyWidgetStore.load(), today: WidgetSnapshotStore.load())
        // Refresh after midnight so "eaten" resets, and every 30 minutes otherwise.
        let midnight = Calendar.current.startOfDay(for: .now).addingTimeInterval(86_400 + 60)
        let next = min(midnight, Date.now.addingTimeInterval(1800))
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

/// Calories and protein left today.
struct FuelWidget: Widget {
    init() { MonoFonts.register() }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FuelWidget", provider: DailyProvider()) { entry in
            FuelWidgetView(entry: entry).containerBackground(MonoColor.bgBase, for: .widget)
        }
        .configurationDisplayName("Fuel left today")
        .description("Calories and protein left for today.")
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryInline])
    }
}

/// Weekly streak, the week so far, and the next workout with readiness.
struct StreakWidget: Widget {
    init() { MonoFonts.register() }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StreakWidget", provider: DailyProvider()) { entry in
            StreakWidgetView(entry: entry).containerBackground(MonoColor.bgBase, for: .widget)
        }
        .configurationDisplayName("Streak & next workout")
        .description("Your weekly streak, this week and what's next.")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}

struct FuelWidgetView: View {
    let entry: DailyEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let s = entry.snapshot ?? .placeholder
        let eaten = s.eaten(on: entry.date)
        let kcalLeft = max(0, s.kcalTarget - eaten.kcal), proteinLeft = max(0, s.proteinTargetG - eaten.protein)
        switch family {
        case .accessoryInline:
            Text("\(kcalLeft) kcal · \(proteinLeft) g protein left")
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Text("FUEL LEFT").font(.custom(MonoFontFamily.mono, size: 10))
                Text("\(kcalLeft) kcal").font(MonoFonts.displayFont(size: 16))
                Text("\(proteinLeft) g protein").font(.custom(MonoFontFamily.body, size: 11))
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                Text("FUEL LEFT").font(.custom(MonoFontFamily.mono, size: 10)).foregroundStyle(MonoColor.primary)
                Text("\(kcalLeft)").font(MonoFonts.displayFont(size: 34)).foregroundStyle(MonoColor.textPrimary)
                Text("kcal").font(.custom(MonoFontFamily.body, size: 12)).foregroundStyle(MonoColor.secondary)
                Spacer(minLength: 0)
                Gauge(value: Double(min(eaten.protein, max(1, s.proteinTargetG))), in: 0...Double(max(1, s.proteinTargetG))) {
                    EmptyView()
                }
                .gaugeStyle(.accessoryLinearCapacity).tint(MonoColor.primary)
                Text("\(proteinLeft) g protein left").font(.custom(MonoFontFamily.body, size: 11)).foregroundStyle(MonoColor.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct StreakWidgetView: View {
    let entry: DailyEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let streak = entry.snapshot?.streakWeeks ?? 0
        let t = entry.today
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading) {
                Text(streak > 0 ? "\(streak)-WEEK STREAK" : "THIS WEEK").font(.custom(MonoFontFamily.mono, size: 10))
                Text("\(t.completedThisWeek)/\(t.daysPerWeek) sessions").font(MonoFonts.displayFont(size: 16))
                Text("Next: \(t.sessionLabel)").font(.custom(MonoFontFamily.body, size: 11))
            }
        default:
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill").foregroundStyle(MonoColor.primary)
                    Text(streak > 0 ? "\(streak) wk" : "Start").font(.custom(MonoFontFamily.mono, size: 12)).foregroundStyle(MonoColor.primary)
                }
                Text("\(t.completedThisWeek)/\(t.daysPerWeek)").font(MonoFonts.displayFont(size: 30)).foregroundStyle(MonoColor.textPrimary)
                Text("this week").font(.custom(MonoFontFamily.body, size: 12)).foregroundStyle(MonoColor.secondary)
                Spacer(minLength: 0)
                Text("Next: \(t.sessionLabel)").font(.custom(MonoFontFamily.body, size: 12)).foregroundStyle(MonoColor.textPrimary).lineLimit(1)
                if let r = t.readinessPercent {
                    Text("Readiness \(r)%").font(.custom(MonoFontFamily.mono, size: 10)).foregroundStyle(MonoColor.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
