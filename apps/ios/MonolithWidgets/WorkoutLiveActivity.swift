import ActivityKit
import DesignSystem
import SwiftUI
import WidgetKit

/// F6 / F8: Lock Screen & Dynamic Island Live Activity using Design System v6.1
/// (OLED #000000, #CCFF00 primary, 0 px radius buttons, Space Grotesk Bold Italic & JetBrains Mono).
struct WorkoutLiveActivity: Widget {
    init() { MonoFonts.register() }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            LiveActivityLockScreenView(context: context)
                .activityBackgroundTint(MonoColor.bgBase)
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
                    LiveActivityRestReadout(state: context.state)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        LiveActivityMetaRow(state: context.state, compactHr: true)
                        ProgressView(value: context.state.progress).tint(MonoColor.primary)
                        if context.isStale { LiveActivityStaleNote() } else { LiveActivityControls() }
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
}

private struct LiveActivityLockScreenView: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>

    init(context: ActivityViewContext<WorkoutActivityAttributes>) {
        self.context = context
        MonoFonts.register()
    }

    var body: some View {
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
                LiveActivityRestReadout(state: context.state)
            }
            LiveActivityMetaRow(state: context.state, compactHr: false)
            ProgressView(value: context.state.progress).tint(MonoColor.primary)
            if context.isStale { LiveActivityStaleNote() } else { LiveActivityControls() }
        }
        .opacity(context.isStale ? 0.6 : 1)
        .padding(14)
        .background(MonoColor.bgBase)
    }
}

private struct LiveActivityMetaRow: View {
    let state: WorkoutActivityAttributes.ContentState
    let compactHr: Bool

    var body: some View {
        HStack {
            Text("SET \(state.currentSet)/\(state.totalSets) · \(state.targetSummary)")
                .font(.custom(MonoFontFamily.mono, size: 12))
                .foregroundStyle(MonoColor.secondary)
                .monospacedDigit()
            Spacer()
            if let hr = state.heartRate {
                Label(compactHr ? "\(hr)" : "\(hr) BPM", systemImage: "heart.fill")
                    .font(.custom(MonoFontFamily.mono, size: 11))
                    .foregroundStyle(MonoColor.statusOver)
                    .monospacedDigit()
            }
            Text("\(state.completedSets)/\(state.totalSessionSets)")
                .font(.custom(MonoFontFamily.mono, size: 12))
                .foregroundStyle(compactHr ? MonoColor.primary : MonoColor.textPrimary)
                .monospacedDigit()
        }
    }
}

private struct LiveActivityStaleNote: View {
    var body: some View {
        Text("Paused — open Monolith to continue")
            .font(.custom(MonoFontFamily.mono, size: 12))
            .foregroundStyle(MonoColor.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Interactive controls (Design System v6.1: 0 px radius buttons, JetBrains Mono).
private struct LiveActivityControls: View {
    var body: some View {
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
        .buttonBorderShape(.roundedRectangle(radius: MonoRadius.all))
        .font(.custom(MonoFontFamily.mono, size: 12))
    }
}

private struct LiveActivityRestReadout: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            if let end = state.restEndsAt, end > Date.now {
                Text("REST").font(.custom(MonoFontFamily.mono, size: 9)).foregroundStyle(MonoColor.secondary)
                Text(timerInterval: Date.now...end, countsDown: true)
                    .font(.custom(MonoFontFamily.mono, size: 18))
                    .foregroundStyle(MonoColor.primary)
                    .monospacedDigit()
            } else {
                Text("SET").font(.custom(MonoFontFamily.mono, size: 9)).foregroundStyle(MonoColor.secondary)
                Text("\(state.currentSet)/\(state.totalSets)")
                    .font(.custom(MonoFontFamily.mono, size: 18))
                    .foregroundStyle(MonoColor.primary)
                    .monospacedDigit()
            }
        }
    }
}
