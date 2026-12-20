import DesignSystem
import SwiftUI

/// Dashboard tile for body tracking: latest weekly weight, change vs last week, pace status. The dashboard lays
/// `ProgressPhotoButton` over its top-right corner so a weekly photo is one tap.
struct BodyTrackerCard: View {
    let ratePctBw: Double
    @State private var entries = BodyLogStore.shared.entries()
    @State private var metric: BodyMetric = .weight

    var body: some View {
        let weights = entries.compactMap { e in e.weightKg.map { (e.date, $0) } }
        let weekly = BodyTrend.weeklyAverages(weights)
        let pace = BodyTrend.pace(weights: weights, ratePctBw: ratePctBw, targetKg: BodyLogStore.shared.targets().weightKg)
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Body", color: MonoColor.textPrimary)
                Spacer()
                Color.clear.frame(width: 44, height: 28) // room for the camera button laid over this corner
            }
            if let last = weekly.last {
                HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s8) {
                    Text("\(Format.kg(last.average)) KG")
                        .font(MonoFont.display(MonoTypeSize.headline1)).foregroundStyle(MonoColor.textPrimary)
                    if let delta = BodyTrend.weekOverWeek(weekly) {
                        Text(String(format: "%+.1f this week", delta))
                            .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                    }
                }
                HStack(spacing: MonoSpacing.s8) {
                    Text(pace.status.rawValue.uppercased())
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(pace.status == .onPace ? MonoColor.primary : MonoColor.secondary)
                    Spacer()
                    Picker("Metric", selection: $metric) {
                        Text("Weight").tag(BodyMetric.weight)
                        Text("Body fat").tag(BodyMetric.bodyFat)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 150)
                }
                BodyTrendChartView(entries: entries, metric: metric, height: 110)
                if let date = BodyTrend.goalDate(weeksToTarget: pace.weeksToTarget) {
                    Text("Goal weight around \(date.formatted(.dateTime.month(.abbreviated).day()))")
                        .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                }
            } else {
                Text("Log your weight, measurements and weekly photos to track your goal.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }
        }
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
