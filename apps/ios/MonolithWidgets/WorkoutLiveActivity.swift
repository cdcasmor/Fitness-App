import ActivityKit
import DesignSystem
import SwiftUI
import WidgetKit

/// F6 / F8: Lock Screen & Dynamic Island Live Activity with glass surface and monospaced set/rep/rest numerals.
struct WorkoutLiveActivity: Widget {
    init() { MonoFonts.register() }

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
                            .font(.custom(MonoFontFamily.mono, size: 10))
                            .foregroundStyle(MonoColor.primary)
                        Text(context.state.exerciseName)
                            .font(MonoFonts.displayFont(size: 14))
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
                                .font(.custom(MonoFontFamily.mono, size: 12))
                                .foregroundStyle(MonoColor.secondary)
                                .monospacedDigit()
                            Spacer()
                            if let hr = context.state.heartRate {
                                Label("\(hr)", systemImage: "heart.fill")
                                    .font(.custom(MonoFontFamily.mono, size: 11))
                                    .foregroundStyle(MonoColor.statusOver)
                                    .monospacedDigit()
                            }
                            Text("\(context.state.completedSets)/\(context.state.totalSessionSets)")
                                .font(.custom(MonoFontFamily.mono, size: 12))
                                .foregroundStyle(MonoColor.primary)
                                .monospacedDigit()
                        }
                        ProgressView(value: context.state.progress)
                            .tint(MonoColor.primary)
                        if context.isStale { staleNote() } else { controls() }
                    }
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: "dumbbell.fill")
                        .font(MonoFonts.displayFont(size: 11))
                        .foregroundStyle(MonoColor.primary)
                    Text("\(context.state.currentSet)/\(context.state.totalSets)")
                        .font(.custom(MonoFontFamily.mono, size: 12))
                        .foregroundStyle(MonoColor.textPrimary)
                        .monospacedDigit()
                }
            } compactTrailing: {
                if let end = context.state.restEndsAt, end > Date.now {
                    Text(timerInterval: Date.now...end, countsDown: true)
                        .font(.custom(MonoFontFamily.mono, size: 12))
                        .foregroundStyle(MonoColor.primary)
                        .monospacedDigit()
                        .frame(maxWidth: 46)
                } else {
                    Text("GO")
                        .font(.custom(MonoFontFamily.mono, size: 11))
                        .foregroundStyle(MonoColor.primary)
                }
            } minimal: {
                Image(systemName: "dumbbell.fill")
                    .font(MonoFonts.displayFont(size: 11))
                    .foregroundStyle(MonoColor.primary)
            }
        }
    }

    private func lockScreenBanner(context: ActivityViewContext<WorkoutActivityAttributes>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.sessionLabel)
                        .font(.custom(MonoFontFamily.mono, size: 11))
                        .foregroundStyle(MonoColor.primary)
                    Text(context.state.exerciseName)
                        .font(MonoFonts.displayFont(size: 16))
                        .foregroundStyle(MonoColor.textPrimary)
                        .lineLimit(1)
                }
                Spacer()
                restOrSetReadout(state: context.state)
            }

            HStack {
                Text("SET \(context.state.currentSet)/\(context.state.totalSets) · \(context.state.targetSummary)")
                    .font(.custom(MonoFontFamily.mono, size: 12))
                    .foregroundStyle(MonoColor.secondary)
                    .monospacedDigit()
                Spacer()
                if let hr = context.state.heartRate {
                    Label("\(hr) BPM", systemImage: "heart.fill")
                        .font(.custom(MonoFontFamily.mono, size: 11))
                        .foregroundStyle(MonoColor.statusOver)
                        .monospacedDigit()
                }
                Text("\(context.state.completedSets)/\(context.state.totalSessionSets)")
                    .font(.custom(MonoFontFamily.mono, size: 12))
                    .foregroundStyle(MonoColor.textPrimary)
                    .monospacedDigit()
            }

            ProgressView(value: context.state.progress)
                .tint(MonoColor.primary)
            if context.isStale { staleNote() } else { controls() }
        }
        .opacity(context.isStale ? 0.6 : 1)
        .padding(14)
        .modifier(LiveActivityGlassBackground())
    }


    /// Shown once nobody has updated the activity for a while (see WorkoutLiveActivityManager.staleDate).
    private func staleNote() -> some View {
        Text("Paused — open Monolith to continue")
            .font(.custom(MonoFontFamily.mono, size: 12))
            .foregroundStyle(MonoColor.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Interactive controls (owner, 16 Dec): complete the set, skip the exercise, end the workout.
    private func controls() -> some View {
        HStack(spacing: 8) {
            Button(intent: WorkoutCommandIntent(.completeSet)) {
                Label("Set done", systemImage: "checkmark").frame(maxWidth: .infinity)
            }
            .tint(MonoColor.primary).foregroundStyle(MonoColor.onPrimary)
            Button(intent: WorkoutCommandIntent(.skipExercise)) {
                Label("Skip", systemImage: "forward.end").frame(maxWidth: .infinity)
            }
            .tint(MonoColor.surfaceContainer).foregroundStyle(MonoColor.textPrimary)
            Button(intent: WorkoutCommandIntent(.endWorkout)) {
                Label("End", systemImage: "stop.fill").frame(maxWidth: .infinity)
            }
            .tint(MonoColor.surfaceContainer).foregroundStyle(MonoColor.textPrimary)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .font(.custom(MonoFontFamily.mono, size: 12))
    }

    @ViewBuilder
    private func restOrSetReadout(state: WorkoutActivityAttributes.ContentState) -> some View {
        if let end = state.restEndsAt, end > Date.now {
            VStack(alignment: .trailing, spacing: 2) {
                Text("REST")
                    .font(.custom(MonoFontFamily.mono, size: 9))
                    .foregroundStyle(MonoColor.secondary)
                Text(timerInterval: Date.now...end, countsDown: true)
                    .font(.custom(MonoFontFamily.mono, size: 18))
                    .foregroundStyle(MonoColor.primary)
                    .monospacedDigit()
            }
        } else {
            VStack(alignment: .trailing, spacing: 2) {
                Text("SET")
                    .font(.custom(MonoFontFamily.mono, size: 9))
                    .foregroundStyle(MonoColor.secondary)
                Text("\(state.currentSet)/\(state.totalSets)")
                    .font(.custom(MonoFontFamily.mono, size: 18))
                    .foregroundStyle(MonoColor.primary)
                    .monospacedDigit()
            }
        }
    }
}

/// Solid black like the app (the glass version drew a light rim that read as a grey border).
private struct LiveActivityGlassBackground: ViewModifier {
    func body(content: Content) -> some View {
        content.background(MonoColor.bgBase)
    }
}
