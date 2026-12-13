import ActivityKit
import DesignSystem
import SwiftUI
import WidgetKit

/// F6 / F8: Lock Screen & Dynamic Island Live Activity with glass surface and monospaced set/rep/rest numerals.
struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            lockScreenBanner(context: context)
                .activityBackgroundTint(Color.clear)
                .activitySystemActionForegroundColor(MonoColor.primary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.attributes.sessionLabel)
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(MonoColor.primary)
                        Text(context.state.exerciseName)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(MonoColor.textPrimary)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    restOrSetReadout(state: context.state)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        HStack {
                            Text("SET \(context.state.currentSet)/\(context.state.totalSets) · \(context.state.targetSummary)")
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .foregroundStyle(MonoColor.secondary)
                                .monospacedDigit()
                            Spacer()
                            Text("\(context.state.completedSets)/\(context.state.totalSessionSets)")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(MonoColor.primary)
                                .monospacedDigit()
                        }
                        ProgressView(value: context.state.progress)
                            .tint(MonoColor.primary)
                    }
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(MonoColor.primary)
                    Text("\(context.state.currentSet)/\(context.state.totalSets)")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(MonoColor.textPrimary)
                        .monospacedDigit()
                }
            } compactTrailing: {
                if let end = context.state.restEndsAt, end > Date.now {
                    Text(timerInterval: Date.now...end, countsDown: true)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(MonoColor.primary)
                        .monospacedDigit()
                        .frame(maxWidth: 46)
                } else {
                    Text("GO")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(MonoColor.primary)
                }
            } minimal: {
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(MonoColor.primary)
            }
        }
    }

    private func lockScreenBanner(context: ActivityViewContext<WorkoutActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.sessionLabel)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(MonoColor.primary)
                    Text(context.state.exerciseName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(MonoColor.textPrimary)
                        .lineLimit(1)
                }
                Spacer()
                restOrSetReadout(state: context.state)
            }

            HStack {
                Text("SET \(context.state.currentSet)/\(context.state.totalSets) · \(context.state.targetSummary)")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(MonoColor.secondary)
                    .monospacedDigit()
                Spacer()
                Text("\(context.state.completedSets)/\(context.state.totalSessionSets)")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(MonoColor.textPrimary)
                    .monospacedDigit()
            }

            ProgressView(value: context.state.progress)
                .tint(MonoColor.primary)
        }
        .padding(14)
        .modifier(LiveActivityGlassBackground())
    }

    @ViewBuilder
    private func restOrSetReadout(state: WorkoutActivityAttributes.ContentState) -> some View {
        if let end = state.restEndsAt, end > Date.now {
            VStack(alignment: .trailing, spacing: 2) {
                Text("REST")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(MonoColor.secondary)
                Text(timerInterval: Date.now...end, countsDown: true)
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(MonoColor.primary)
                    .monospacedDigit()
            }
        } else {
            VStack(alignment: .trailing, spacing: 2) {
                Text("SET")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(MonoColor.secondary)
                Text("\(state.currentSet)/\(state.totalSets)")
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(MonoColor.primary)
                    .monospacedDigit()
            }
        }
    }
}

private struct LiveActivityGlassBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .background(MonoColor.surface.opacity(0.35))
                .glassEffect(.regular)
        } else {
            content
                .background(.ultraThinMaterial)
                .background(MonoColor.surface.opacity(0.45))
        }
    }
}
