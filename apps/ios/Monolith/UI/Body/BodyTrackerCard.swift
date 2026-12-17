import DesignSystem
import SwiftUI

/// Dashboard tile for body tracking: latest weekly weight, change vs last week, pace status.
struct BodyTrackerCard: View {
    let ratePctBw: Double
    @State private var entries = BodyLogStore.shared.entries()

    var body: some View {
        let weights = entries.compactMap { e in e.weightKg.map { (e.date, $0) } }
        let weekly = BodyTrend.weeklyAverages(weights)
        let pace = BodyTrend.pace(weights: weights, ratePctBw: ratePctBw, targetKg: BodyLogStore.shared.targets().weightKg)
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Body", color: MonoColor.textPrimary)
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.system(size: MonoTypeSize.label1, weight: .semibold))
                    .foregroundStyle(MonoColor.primary)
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
                Text(pace.status.rawValue.uppercased())
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(pace.status == .onPace ? MonoColor.primary : MonoColor.secondary)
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
