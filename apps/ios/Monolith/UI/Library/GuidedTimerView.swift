import DesignSystem
import SwiftUI

/// R4-1: auto-advancing guided timer for alternative workouts (rounds, intervals, rests).
struct GuidedTimerView: View {
    let blocks: [LibraryCatalog.TimedBlock]
    @Binding var completed: Set<Int>
    @State private var index = 0
    @State private var remaining = 0
    @State private var paused = false
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var current: LibraryCatalog.TimedBlock? { blocks.indices.contains(index) ? blocks[index] : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            if let current {
                MonoLabel(text: "Block \(index + 1) of \(blocks.count)", color: MonoColor.secondary)
                Text(current.name)
                    .font(MonoFont.display(MonoTypeSize.headline1))
                    .foregroundStyle(current.isRest ? MonoColor.secondary : MonoColor.primary)
                Text(QuickSessionPlayer.clock(TimeInterval(remaining)))
                    .font(MonoFont.display(MonoTypeSize.display1)).monospacedDigit()
                    .foregroundStyle(MonoColor.textPrimary)
                ProgressView(value: Double(current.seconds - remaining), total: Double(max(1, current.seconds)))
                    .tint(MonoColor.primary)
                if blocks.indices.contains(index + 1) {
                    MonoLabel(text: "Next: \(blocks[index + 1].name)", color: MonoColor.secondary)
                }
                HStack(spacing: MonoSpacing.s12) {
                    SecondaryButton(title: paused ? "Resume" : "Pause") { paused.toggle() }
                    SecondaryButton(title: "Skip block") { advance() }
                }
            } else {
                Label("All blocks done — rate it and save below.", systemImage: "checkmark.seal.fill")
                    .font(MonoFont.body()).foregroundStyle(MonoColor.primary)
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .onAppear { remaining = blocks.first?.seconds ?? 0 }
        .onReceive(tick) { _ in
            guard !paused, current != nil else { return }
            if remaining > 1 { remaining -= 1 } else { advance() }
            if (1...3).contains(remaining) { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        }
    }

    private func advance() {
        completed.insert(index)
        index += 1
        remaining = current?.seconds ?? 0
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
