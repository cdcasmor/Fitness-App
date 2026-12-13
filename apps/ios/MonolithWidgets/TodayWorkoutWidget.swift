import DesignSystem
import SwiftUI
import WidgetKit

struct TodayWorkoutEntry: TimelineEntry {
    let date: Date
    let snapshot: TodayWorkoutSnapshot
}

struct TodayWorkoutProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayWorkoutEntry {
        TodayWorkoutEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayWorkoutEntry) -> Void) {
        completion(TodayWorkoutEntry(date: .now, snapshot: WidgetSnapshotStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayWorkoutEntry>) -> Void) {
        let entry = TodayWorkoutEntry(date: .now, snapshot: WidgetSnapshotStore.load())
        let refresh = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

/// F8: Home Screen widget showing today's workout, weekly progress, and readiness summary.
struct TodayWorkoutWidget: Widget {
    let kind = "TodayWorkoutWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodayWorkoutProvider()) { entry in
            TodayWorkoutWidgetView(snapshot: entry.snapshot)
                .containerBackground(MonoColor.bgBase, for: .widget)
        }
        .configurationDisplayName("Today's Workout")
        .description("Quick glance at today's training session and weekly progress.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct TodayWorkoutWidgetView: View {
    let snapshot: TodayWorkoutSnapshot
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .systemMedium {
            mediumLayout
        } else {
            smallLayout
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("MONOLITH")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(MonoColor.primary)
                Spacer()
                Text("W\(snapshot.week)")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            Text("Today's workout")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(MonoColor.secondary)
            Text(snapshot.sessionLabel)
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(MonoColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text("\(snapshot.exerciseCount) exercises")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(MonoColor.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var mediumLayout: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("MONOLITH · WEEK \(snapshot.week)")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(MonoColor.primary)
                Text(snapshot.sessionLabel)
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(MonoColor.textPrimary)
                    .lineLimit(1)
                Text("\(snapshot.exerciseCount) exercises · \(snapshot.goalLabel)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(MonoColor.secondary)
                Spacer(minLength: 0)
                Text("\(snapshot.completedThisWeek) of \(snapshot.daysPerWeek) sessions this week")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(MonoColor.textPrimary)
            }
            Spacer(minLength: 0)
            VStack(spacing: 4) {
                Text(snapshot.readinessPercent.map { "\($0)%" } ?? "--%")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(snapshot.readinessPercent != nil ? MonoColor.primary : MonoColor.secondary)
                Text("Readiness")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(MonoColor.secondary)
            }
            .padding(12)
            .background(MonoColor.surfaceContainer)
        }
    }
}
