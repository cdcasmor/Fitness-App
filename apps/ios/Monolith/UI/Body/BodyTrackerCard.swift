import DesignSystem
import SwiftUI

/// Dashboard tile for body tracking (Today and Progress): the selected metric's latest value, its weekly change,
/// a one-line note, and the trend chart. Today lays its photo quick-action button over the top-right corner, so
/// it passes `reservesActionSpace` to keep the header clear there.
struct BodyTrackerCard: View {
    let ratePctBw: Double
    var reservesActionSpace = false
    @State private var entries = BodyLogStore.shared.entries()
    @State private var metric: BodyMetric = .weight

    var body: some View {
        let weights = entries.compactMap { e in e.weightKg.map { (e.date, $0) } }
        let pace = BodyTrend.pace(weights: weights, ratePctBw: ratePctBw, targetKg: BodyLogStore.shared.targets().weightKg)
        let headline = metric == .bodyFat
            ? BodyCardSummary.bodyFatHeadline(entries)
            : BodyCardSummary.weightHeadline(weights, paceNote: pace.status.rawValue)
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack(spacing: MonoSpacing.s8) {
                MonoLabel(text: "Body", color: MonoColor.textPrimary)
                Spacer()
                Picker("Metric", selection: $metric) {
                    Text("Weight").tag(BodyMetric.weight)
                    Text("Body fat").tag(BodyMetric.bodyFat)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 160)
                if reservesActionSpace { Color.clear.frame(width: 44, height: 28) }
            }
            HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s8) {
                Text("\(headline.value) \(headline.unit)")
                    .font(MonoFont.display(MonoTypeSize.headline1)).foregroundStyle(MonoColor.textPrimary)
                    .contentTransition(.numericText())
                if let delta = headline.delta {
                    Text(delta).font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                }
            }
            Text(headline.note.uppercased())
                .font(MonoFont.mono(MonoTypeSize.label2))
                .foregroundStyle(metric == .weight && pace.status == .onPace ? MonoColor.primary : MonoColor.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if headline.value != "—" {
                BodyTrendChartView(entries: entries, metric: metric, height: 110)
            }
            if metric == .weight, let date = BodyTrend.goalDate(weeksToTarget: pace.weeksToTarget) {
                Text("Goal weight around \(date.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: metric)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s16)
        .monoGlassTile()
        .onReceive(NotificationCenter.default.publisher(for: BodyLogStore.didChange)) { _ in
            entries = BodyLogStore.shared.entries()
        }
    }
}

/// One tap to the progress-photo capture from the dashboard, with a dot when this week's photos are due.
struct ProgressPhotoButton: View {
    let action: () -> Void
    @State private var due = ProgressPhotoStore.shared.isDue()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Button(action: action) {
            Image(systemName: "camera.fill")
                .font(.system(size: MonoTypeSize.body, weight: .semibold))
                .foregroundStyle(MonoColor.onPrimary)
                .frame(width: 44, height: 44)
                .background(MonoColor.primary, in: Circle())
                .overlay(alignment: .topTrailing) {
                    if due {
                        Circle().fill(MonoColor.statusLow).frame(width: 12, height: 12)
                            .overlay(Circle().stroke(MonoColor.bgBase, lineWidth: 2))
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Take progress photos")
        .accessibilityValue(due ? "Due this week" : "")
        .onAppear { due = ProgressPhotoStore.shared.isDue() }
        .onChange(of: scenePhase) { _, _ in due = ProgressPhotoStore.shared.isDue() }
    }
}
