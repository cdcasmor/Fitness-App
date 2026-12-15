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
                Text(exerciseName.uppercased())
                    .font(MonoFont.display(MonoTypeSize.title))
                    .foregroundStyle(MonoColor.textPrimary)
                Spacer()
                if history.totalSessions > 0 {
                    MonoLabel(text: "\(history.totalSessions) SESSIONS", color: MonoColor.primary)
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

    private var statStrip: some View {
        HStack(spacing: MonoSpacing.s8) {
            statTile(
                label: "BEST LOAD",
                value: history.bestLoadKg > 0 ? "\(Format.kg(history.bestLoadKg)) KG" : "BW",
                accent: false
            )
            statTile(
                label: "EST. 1RM PR",
                value: history.bestE1RMKg > 0 ? "\(Format.kg(history.bestE1RMKg)) KG" : "—",
                accent: true
            )
            statTile(label: "LOGGED SETS", value: "\(history.totalSets)", accent: false)
        }
    }

    private func statTile(label: String, value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(label)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
            Text(value)
                .font(MonoFont.number(MonoTypeSize.title))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s8)
        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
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

    private var recentRows: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "Recent entries", color: MonoColor.secondary)
            ForEach(history.points.reversed().prefix(4)) { point in
                HStack {
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        Text(point.date.formatted(date: .abbreviated, time: .omitted).uppercased())
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.secondary)
                        Text("\(Format.kg(point.bestLoadKg)) KG × \(point.bestReps) @ RPE \(Format.kg(point.bestRpe))")
                            .font(MonoFont.mono(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.textPrimary)
                    }
                    Spacer()
                    if point.isPR {
                        Text("PR")
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.onPrimary)
                            .padding(.horizontal, MonoSpacing.s8)
                            .padding(.vertical, MonoSpacing.s4)
                            .background(MonoColor.primary)
                    } else {
                        MonoLabel(text: "\(point.setCount) SETS", color: MonoColor.secondary)
                    }
                }
                .padding(MonoSpacing.s8)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
        }
    }
}
