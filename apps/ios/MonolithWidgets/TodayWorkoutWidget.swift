import DesignSystem
import SwiftUI
import WidgetKit

struct TodayWorkoutEntry: TimelineEntry {
    let date: Date
    let snapshot: TodayWorkoutSnapshot
}

struct TodayWorkoutProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayWorkoutEntry { TodayWorkoutEntry(date: .now, snapshot: .placeholder) }

    func getSnapshot(in context: Context, completion: @escaping (TodayWorkoutEntry) -> Void) {
        completion(TodayWorkoutEntry(date: .now, snapshot: context.isPreview ? .placeholder : WidgetSnapshotStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayWorkoutEntry>) -> Void) {
        let entry = TodayWorkoutEntry(date: .now, snapshot: WidgetSnapshotStore.load())
        let refresh = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(refresh)))
    }
}

/// F8: Home + Lock Screen widget in the app's design language (black, lime, italic display
/// heading, mono labels, rounded surfaces, no outlines — owner, 16 Dec).
struct TodayWorkoutWidget: Widget {
    let kind = "TodayWorkoutWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TodayWorkoutProvider()) { entry in
            TodayWorkoutWidgetView(snapshot: entry.snapshot)
                .containerBackground(MonoColor.bgBase, for: .widget)
        }
        .configurationDisplayName("Today's Workout")
        .description("Today's session, your week and readiness.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline, .accessoryCircular])
    }
}

private enum WFont {
    static func display(_ size: CGFloat) -> Font { MonoFonts.displayFont(size: size) }
    static func mono(_ size: CGFloat) -> Font { .custom(MonoFontFamily.mono, size: size) }
    static func body(_ size: CGFloat) -> Font { .custom(MonoFontFamily.body, size: size) }
}

struct TodayWorkoutWidgetView: View {
    let snapshot: TodayWorkoutSnapshot
    @Environment(\.widgetFamily) private var family

    init(snapshot: TodayWorkoutSnapshot) {
        self.snapshot = snapshot
        MonoFonts.register()
    }

    var body: some View {
        switch family {
        case .systemMedium: medium
        case .accessoryRectangular: lockRect
        case .accessoryInline: Text("\(snapshot.sessionLabel) · Week \(snapshot.week)")
        case .accessoryCircular: lockCircle
        default: small
        }
    }

    private var header: some View {
        HStack {
            Text("TODAY").font(WFont.mono(10)).tracking(1).foregroundStyle(MonoColor.primary)
            Spacer()
            Text("WEEK \(snapshot.week)/6").font(WFont.mono(10)).foregroundStyle(MonoColor.secondary)
        }
    }

    private var title: some View {
        Text(snapshot.sessionLabel)
            .font(WFont.display(26)).foregroundStyle(MonoColor.textPrimary)
            .lineLimit(1).minimumScaleFactor(0.7)
    }

    private var weekDots: some View {
        let trained = Set(snapshot.trainedDays ?? [])
        let today = (Calendar(identifier: .iso8601).component(.weekday, from: .now) + 5) % 7
        return HStack(spacing: 5) {
            ForEach(0..<7, id: \.self) { i in
                Circle()
                    .fill(trained.contains(i) ? MonoColor.primary : MonoColor.surfaceContainer)
                    .frame(width: 9, height: 9)
                    .overlay(Circle().stroke(i == today && !trained.contains(i) ? MonoColor.primary : .clear, lineWidth: 1.5))
            }
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            Spacer(minLength: 0)
            title
            Text("\(snapshot.exerciseCount) exercises").font(WFont.mono(11)).foregroundStyle(MonoColor.primary)
            weekDots
        }
    }

    private var medium: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                header
                title
                ForEach((snapshot.topExercises ?? []).prefix(3), id: \.self) { line in
                    Text(line).font(WFont.body(11)).foregroundStyle(MonoColor.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                weekDots
            }
            VStack(spacing: 2) {
                Text(snapshot.readinessPercent.map(String.init) ?? "--")
                    .font(WFont.display(28))
                    .foregroundStyle(snapshot.readinessPercent != nil ? MonoColor.primary : MonoColor.secondary)
                Text("READINESS").font(WFont.mono(8)).tracking(1).foregroundStyle(MonoColor.secondary)
            }
            .frame(width: 84, height: 84)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var lockRect: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("TODAY · WEEK \(snapshot.week)").font(WFont.mono(10))
            Text(snapshot.sessionLabel).font(WFont.display(18)).lineLimit(1).minimumScaleFactor(0.75)
            Text("\(snapshot.exerciseCount) exercises").font(WFont.body(11)).lineLimit(1)
        }
    }

    private var lockCircle: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Text("W\(snapshot.week)").font(WFont.mono(11))
                Text(String(snapshot.sessionLabel.prefix(1))).font(WFont.display(16))
            }
        }
    }
}
