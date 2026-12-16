import Charts
import DesignSystem
import SwiftUI

/// Per-exercise history & PR trend card embedded in Workout Details and Exercise Detail.
struct ExerciseHistoryCard: View {
    let exerciseName: String
    let history: HistoryMetrics.ExerciseHistory

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                Text(exerciseName)
                    .font(MonoFont.display(MonoTypeSize.title))
                    .foregroundStyle(MonoColor.textPrimary)
                Spacer()
                if history.totalSessions > 0 {
                    Text(history.totalSessions == 1 ? "1 session" : "\(history.totalSessions) sessions")
                        .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
                }
            }

            if history.points.isEmpty {
                Text("Complete a session with \(exerciseName) to track load progression and personal records.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            } else {
                statStrip
                prChart
                recentRows
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    /// One compact line instead of three boxed tiles (they repeated what the chart and list show).
    private var statStrip: some View {
        HStack(spacing: MonoSpacing.s16) {
            stat("Best", history.bestLoadKg > 0 ? "\(Format.kg(history.bestLoadKg)) kg" : "BW", accent: false)
            stat("Est. 1RM", history.bestE1RMKg > 0 ? "\(Format.kg(history.bestE1RMKg)) kg" : "—", accent: true)
            stat("Sets", "\(history.totalSets)", accent: false)
        }
    }

    private func stat(_ label: String, _ value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            Text(value)
                .font(MonoFont.number(MonoTypeSize.title))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
    }

    private var prChart: some View {
        Chart(history.points) { point in
            let value = point.estimated1RMKg > 0 ? point.estimated1RMKg : Double(point.bestReps)
            LineMark(
                x: .value("Session", point.date),
                y: .value("Est. 1RM", value)
            )
            .foregroundStyle(MonoColor.primary)
            .lineStyle(StrokeStyle(lineWidth: 2))

            PointMark(
                x: .value("Session", point.date),
                y: .value("Est. 1RM", value)
            )
            .foregroundStyle(point.isPR ? MonoColor.primary : MonoColor.textPrimary)
            .symbolSize(point.isPR ? 64 : 36)
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(MonoColor.outlineGhost)
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(MonoColor.outlineGhost)
                AxisValueLabel()
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .frame(height: 150)
        .padding(.top, MonoSpacing.s4)
    }

    /// One row per training day (same-day duplicates merged), plain rows separated by hairlines.
    private var recentRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Recent").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                .padding(.bottom, MonoSpacing.s4)
            ForEach(Array(HistoryMetrics.onePerDay(history.points).reversed().prefix(4).enumerated()), id: \.element.id) { index, point in
                if index > 0 { Rectangle().fill(MonoColor.surfaceHigh).frame(height: 1) }
                HStack {
                    Text(point.date.formatted(.dateTime.month(.abbreviated).day()))
                        .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                        .frame(width: 64, alignment: .leading)
                    Text("\(Format.kg(point.bestLoadKg)) kg × \(point.bestReps) · RPE \(Format.kg(point.bestRpe))")
                        .font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                    Spacer()
                    if point.isPR {
                        Text("PR").font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.onPrimary)
                            .padding(.horizontal, MonoSpacing.s8).padding(.vertical, 2)
                            .background(MonoColor.primary, in: Capsule())
                    } else {
                        Text("\(point.setCount) sets").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                    }
                }
                .padding(.vertical, MonoSpacing.s8)
            }
        }
    }
}
