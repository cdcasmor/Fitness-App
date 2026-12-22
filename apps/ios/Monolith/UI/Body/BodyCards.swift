import Charts
import DesignSystem
import SwiftUI

/// Goal + measured pace vs the goal's planned weekly rate.
struct BodyGoalPaceCard: View {
    let goal: BodyGoal
    let pace: BodyTrend.Pace
    let targets: BodyTargets
    let latestWeight: Double?
    /// When the target needs a different goal than the saved one (D-74): what it needs, in a sentence.
    var mismatch: String? = nil
    let onEditGoal: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Goal + pace", color: MonoColor.textPrimary)
                Spacer()
                Button("Set goal", action: onEditGoal)
                    .font(MonoFont.label(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.primary)
            }
            Text(pace.status.rawValue.uppercased())
                .font(MonoFont.display(MonoTypeSize.title))
                .foregroundStyle(pace.status == .onPace ? MonoColor.primary : MonoColor.textPrimary)
            HStack(spacing: MonoSpacing.s16) {
                cell("PLANNED", rate(pace.plannedKgPerWeek))
                cell("ACTUAL", pace.actualKgPerWeek.map(rate) ?? "—")
                cell("TARGET", targetText)
            }
            if let mismatch {
                Button(action: onEditGoal) {
                    HStack(alignment: .top, spacing: MonoSpacing.s8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(MonoColor.statusLow)
                        Text(mismatch).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Text("UPDATE").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
                    }
                }
                .buttonStyle(.plain)
            }
            if let date = BodyTrend.goalDate(weeksToTarget: pace.weeksToTarget) {
                Text("At this pace you reach your target around \(date.formatted(.dateTime.month(.abbreviated).day())).")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }

    private var targetText: String {
        var parts: [String] = []
        if let w = targets.weightKg { parts.append("\(Format.kg(w)) KG") }
        if let bf = targets.bfPct { parts.append(String(format: "%.0f%%", bf)) }
        return parts.isEmpty ? "—" : parts.joined(separator: " · ")
    }

    private func rate(_ kg: Double) -> String { String(format: "%+.2f KG/WK", kg) }

    private func cell(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: label)
            Text(value).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Shared interactive Swift Charts trend view used by both BodyTrendCard and BodyTrackerCard (M6).
struct BodyTrendChartView: View {
    let entries: [BodyLogEntry]
    let metric: BodyMetric
    var height: CGFloat = 160
    @State private var selectedDate: Date?

    /// Last 12 weeks only, so an old reading doesn't stretch the date axis.
    private var raw: [(Date, Double)] {
        let cutoff = Date.now.addingTimeInterval(-84 * 86_400)
        return entries.filter { $0.date >= cutoff }.compactMap { e in metric.value(e).map { (e.date, $0) } }
    }

    private var selectedPoint: (Date, Double)? {
        guard let target = selectedDate, !raw.isEmpty else { return nil }
        return raw.min { abs($0.0.timeIntervalSince(target)) < abs($1.0.timeIntervalSince(target)) }
    }

    var body: some View {
        let trend = BodyCardSummary.trendPoints(raw)
        if trend.isEmpty {
            Text("No \(metric.rawValue.lowercased()) logged in the last 12 weeks.")
                .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                .frame(maxWidth: .infinity, minHeight: min(height, 90))
        } else {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                if let sel = selectedPoint {
                    Text("\(sel.0.formatted(.dateTime.month(.abbreviated).day())): \(String(format: "%.1f %@", sel.1, metric.unit))")
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.primary)
                } else if raw.count < 2 {
                    Text("Log one more \(metric == .weight ? "weigh-in" : "reading") to see your trend")
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.secondary)
                }
                Chart {
                    ForEach(Array(raw.enumerated()), id: \.offset) { _, p in
                        PointMark(x: .value("Day", p.0), y: .value(metric.rawValue, p.1))
                            .foregroundStyle(raw.count < 2 ? MonoColor.primary : MonoColor.secondary.opacity(0.5))
                            .symbolSize(raw.count < 2 ? 48 : 16)
                    }
                    ForEach(Array(trend.enumerated()), id: \.offset) { _, w in
                        LineMark(x: .value("Week", w.date), y: .value("Weekly average", w.value))
                            .foregroundStyle(MonoColor.primary).lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    if let sel = selectedPoint {
                        RuleMark(x: .value("Selected", sel.0))
                            .foregroundStyle(MonoColor.primary.opacity(0.4))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    }
                }
                .chartXScale(domain: BodyCardSummary.dateDomain(raw.map(\.0)) ?? Date.now...Date.now)
                .chartXSelection(value: $selectedDate)
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                            .font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                    }
                }
                .frame(height: height)
                .accessibilityLabel("\(metric.rawValue) weekly average trend")
            }
        }
    }
}

/// Weekly-average trend line with the raw entries as faint points.
struct BodyTrendCard: View {
    let entries: [BodyLogEntry]
    @Binding var metric: BodyMetric

    /// Last 12 weeks only, so an old reading doesn't stretch the date axis.
    private var raw: [(Date, Double)] {
        let cutoff = Date.now.addingTimeInterval(-84 * 86_400)
        return entries.filter { $0.date >= cutoff }.compactMap { e in metric.value(e).map { (e.date, $0) } }
    }

    var body: some View {
        let weekly = BodyTrend.weeklyAverages(raw)
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            Picker("Metric", selection: $metric) {
                ForEach(BodyMetric.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            if let last = weekly.last {
                HStack(alignment: .firstTextBaseline) {
                    Text(String(format: "%.1f %@", last.average, metric.unit))
                        .font(MonoFont.display(MonoTypeSize.headline1)).foregroundStyle(MonoColor.textPrimary)
                    if let delta = BodyTrend.weekOverWeek(weekly) {
                        Text(String(format: "%+.1f vs last week", delta))
                            .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                    }
                }
            }
            BodyTrendChartView(entries: entries, metric: metric, height: 160)
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }
}

/// Latest value of each measurement.
struct BodyLatestGrid: View {
    let entries: [BodyLogEntry]

    private struct Item: Identifiable {
        let label: String
        let value: String
        var id: String { label }
    }

    private var items: [Item] {
        var out: [Item] = []
        if let bf = latest(\.bfPct) { out.append(Item(label: "Body fat", value: String(format: "%.1f%%", bf))) }
        for field in BodyLogEntry.measurementFields {
            if let v = latest(field.path) { out.append(Item(label: field.label, value: String(format: "%.1f CM", v))) }
        }
        return out
    }

    var body: some View {
        if !items.isEmpty {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())],
                      alignment: .leading, spacing: MonoSpacing.s12) {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        MonoLabel(text: item.label.uppercased())
                        Text(item.value).font(MonoFont.mono(MonoTypeSize.body)).foregroundStyle(MonoColor.textPrimary)
                    }
                }
            }
            .padding(MonoSpacing.s16)
            .monoGlassTile()
        }
    }

    private func latest(_ path: KeyPath<BodyLogEntry, Double?>) -> Double? {
        entries.last { $0[keyPath: path] != nil }?[keyPath: path]
    }
}
