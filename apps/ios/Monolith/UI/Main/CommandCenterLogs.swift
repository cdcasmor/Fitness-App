import DesignSystem
import SwiftUI

/// Recent session row showing date, duration, volume, and top sets (C2).
struct LogRow: View {
    let log: WorkoutLog

    private var summary: HistoryMetrics.SessionSummary {
        HistoryMetrics.summarize(HistoryMetrics.SessionRecord(log: log), topSetLimit: 2)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    Text(log.sessionLabel)
                        .font(MonoFont.display(MonoTypeSize.title))
                        .foregroundStyle(MonoColor.textPrimary)
                    MonoLabel(text: log.endedAt.formatted(date: .abbreviated, time: .shortened))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: MonoSpacing.s4) {
                    MonoLabel(text: summary.durationLabel, color: MonoColor.primary)
                    MonoLabel(
                        text: "\(summary.totalSets) SETS · \(Format.kg(summary.totalVolumeKg)) KG",
                        color: MonoColor.secondary
                    )
                }
            }

            if !summary.topSets.isEmpty {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    ForEach(summary.topSets) { top in
                        HStack {
                            Text(top.exerciseName.uppercased())
                                .font(MonoFont.mono(MonoTypeSize.label3))
                                .foregroundStyle(MonoColor.secondary)
                                .lineLimit(1)
                            Spacer()
                            Text("\(Format.kg(top.loadKg)) KG × \(top.reps)")
                                .font(MonoFont.mono(MonoTypeSize.label3))
                                .foregroundStyle(MonoColor.textPrimary)
                        }
                    }
                }
                .padding(.top, MonoSpacing.s4)
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}

/// Past workout detail: summary metrics, top sets, every logged set, and check-in answers.
struct WorkoutLogDetailView: View {
    let log: WorkoutLog
    /// Re-read on open: a Fitbit's heart rate reaches Apple Health only after Google Health syncs (D-57).
    @State private var wearableStats = HealthService.SessionStats()

    private var summary: HistoryMetrics.SessionSummary {
        HistoryMetrics.summarize(HistoryMetrics.SessionRecord(log: log), topSetLimit: 3)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: log.endedAt.formatted(date: .complete, time: .shortened), color: MonoColor.primary)
                    MonoHeading(text: log.sessionLabel, size: MonoTypeSize.display2)
                }

                HStack(spacing: MonoSpacing.s8) {
                    statBox(label: "DURATION", value: summary.durationLabel, accent: true)
                    statBox(label: "VOLUME", value: "\(Format.kg(summary.totalVolumeKg)) KG", accent: false)
                    statBox(label: "SETS", value: "\(summary.totalSets)", accent: false)
                }
                WatchStatsRow(stats: wearableStats)

                if !summary.topSets.isEmpty {
                    VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                        MonoLabel(text: "Top sets", color: MonoColor.secondary)
                        ForEach(summary.topSets) { top in
                            HStack {
                                Text(top.exerciseName.uppercased())
                                    .font(MonoFont.mono(MonoTypeSize.label1))
                                    .foregroundStyle(MonoColor.textPrimary)
                                Spacer()
                                MonoLabel(
                                    text: "\(Format.kg(top.loadKg)) KG × \(top.reps) · e1RM \(Format.kg(top.estimated1RMKg))",
                                    color: MonoColor.primary
                                )
                            }
                            .padding(MonoSpacing.s12)
                            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        }
                    }
                }

                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(text: "Logged sets", color: MonoColor.secondary)
                    ForEach(Array(log.sets.enumerated()), id: \.offset) { _, s in
                        HStack {
                            Text(ExerciseCatalog.exercise(s.exerciseId)?.name.uppercased() ?? s.exerciseId)
                                .font(MonoFont.mono(MonoTypeSize.label1))
                                .foregroundStyle(MonoColor.textPrimary)
                            Spacer()
                            MonoLabel(text: "\(Format.kg(s.loadKg)) KG × \(s.reps) @ \(Format.kg(s.rpe))")
                        }
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                }

                if let d = log.difficultyRaw { MonoLabel(text: "DIFFICULTY: \(d.uppercased())", color: MonoColor.primary) }
                if let s = log.sorenessRaw { MonoLabel(text: "SORENESS: \(s.uppercased())") }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .task { wearableStats = await HealthService.shared.sessionStats(start: log.startedAt, end: log.endedAt) }
    }

    private func statBox(label: String, value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(label).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
            Text(value)
                .font(MonoFont.number(MonoTypeSize.headline2))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
