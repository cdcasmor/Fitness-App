import DesignSystem
import SwiftData
import SwiftUI

/// Workout Complete (PRD F-08, `workout_summary`): hero checkmark badge, 2×2 session telemetry grid,
/// NSOD next-session progression breakdown, and pinned flat-lime finish CTA.
struct SummaryView: View {
    let results: [WorkoutFinisher.Result]
    var comparison: PlanComparison.Report?
    /// Lifting share and rests vs plan (22 Dec); nil for summaries opened outside a live workout.
    var rhythm: SessionRhythm.Report? = nil
    let onDone: () -> Void
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @State private var watch = HealthService.SessionStats()

    private var latestLog: WorkoutLog? { logs.first }

    private var stats: WorkoutSummaryMetrics.Stats {
        guard let log = latestLog else { return WorkoutSummaryMetrics.empty }
        return WorkoutSummaryMetrics.compute(startedAt: log.startedAt, endedAt: log.endedAt, sets: log.sets)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s24) {
                SummaryHeroHeader(sessionLabel: latestLog?.sessionLabel)
                SummaryStatGrid(stats: stats)
                WatchStatsRow(stats: watch)
                if Wearable.current.dataArrivesLater && watch.avgHR == nil {
                    MonoLabel(text: "Heart rate shows in History once Google Health syncs")
                }
                if let comparison { PlanComparisonCard(report: comparison) }
                if let rhythm, rhythm.averageRestSeconds != nil { SessionRhythmCard(report: rhythm) }
                CoachWalkNote()
                ShareWorkoutButton(card: WorkoutShareCard(
                    title: latestLog?.sessionLabel ?? "Workout", date: latestLog?.startedAt ?? .now,
                    stats: [("Time", stats.durationText), ("Volume", stats.tonnageText), ("Sets", stats.setsText),
                            (watch.avgHR != nil ? "Avg HR" : "Avg RPE", watch.avgHR.map { "\($0)" } ?? stats.avgRpeText)]))
                progressionSection
            }
            .padding(MonoSpacing.s16)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(title: "Finish workout →", action: onDone)
                .padding(MonoSpacing.s16)
                .background(MonoColor.bgBase)
        }
        .monoScreen()
        .task {
            guard let log = latestLog else { return }
            try? await Task.sleep(for: .seconds(2)) // let the watch finish saving its workout
            watch = await HealthService.shared.sessionStats(start: log.startedAt, end: log.endedAt)
        }
    }

    private var progressionSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Next session targets", color: MonoColor.secondary)
                Spacer()
                MonoLabel(text: "\(results.count) UPDATED", color: MonoColor.primary)
            }
            if results.isEmpty {
                Text("No completed sets to progress.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            } else {
                ForEach(results) { result in
                    ProgressionResultCard(result: result)
                }
            }
        }
    }
}

/// How the session went against the plan (owner, 16 Dec).
struct PlanComparisonCard: View {
    let report: PlanComparison.Report

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                Text("vs. your plan").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                Spacer()
                Text(report.verdict).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.onPrimary)
                    .padding(.horizontal, MonoSpacing.s12).padding(.vertical, MonoSpacing.s4)
                    .background(MonoColor.primary, in: Capsule())
            }
            Text("\(report.doneSets) of \(report.plannedSets) planned sets")
                .font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
            ForEach(report.notes, id: \.self) { note in
                Label(note, systemImage: "circle.fill").labelStyle(BulletLabel())
            }
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}

private struct BulletLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s8) {
            Circle().fill(MonoColor.primary).frame(width: 5, height: 5)
            configuration.title.font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
        }
    }
}
