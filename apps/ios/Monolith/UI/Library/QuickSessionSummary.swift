import DesignSystem
import SwiftUI

/// Summary after a guided / extra session (Cesar, 17 Dec: boxing "extra" gave no summary).
struct QuickSessionSummary: View {
    let item: LibraryCatalog.ProtocolItem
    let startedAt: Date
    let endedAt: Date
    let minutes: Int
    let rpe: Int
    let blocksDone: Int
    let totalBlocks: Int
    let onDone: () -> Void
    @State private var watch = HealthService.SessionStats()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                Image(systemName: "checkmark").font(.system(size: 28, weight: .bold)).foregroundStyle(MonoColor.onPrimary)
                    .frame(width: 56, height: 56).background(MonoColor.primary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                Text("Session logged · \(item.title)").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
                Text("Workout complete").font(MonoFont.display(MonoTypeSize.display2)).foregroundStyle(MonoColor.textPrimary)
                HStack(spacing: MonoSpacing.s12) {
                    tile("Time", "\(minutes) min")
                    tile("Blocks", totalBlocks > 0 ? "\(blocksDone)/\(totalBlocks)" : "—")
                    tile("Effort", "RPE \(rpe)")
                }
                WatchStatsRow(stats: watch)
                ShareWorkoutButton(card: WorkoutShareCard(title: item.title, date: startedAt, stats: [
                    ("Time", "\(minutes) min"), ("Effort", "RPE \(rpe)"),
                    ("Avg HR", watch.avgHR.map { "\($0)" } ?? "—"), ("Active kcal", watch.activeKcal.map(String.init) ?? "—"),
                ]))
            }
            .padding(MonoSpacing.s24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(title: "Finish →", action: onDone).padding(MonoSpacing.s16).background(MonoColor.bgBase)
        }
        .monoScreen()
        .task {
            try? await Task.sleep(for: .seconds(2))
            watch = await HealthService.shared.sessionStats(start: startedAt, end: endedAt)
        }
    }

    private func tile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            Text(value).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
        }
        .padding(MonoSpacing.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
