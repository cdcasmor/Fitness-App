import DesignSystem
import SwiftData
import SwiftUI

/// L1: runs a standalone/quick session — live timer, tick off blocks, rate effort, save to history.
struct QuickSessionPlayer: View {
    let item: LibraryCatalog.ProtocolItem
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var startedAt = Date.now
    @State private var done: Set<Int> = []
    @State private var rpe: Double = 6
    @State private var confirmDiscard = false
    @State private var finished: (minutes: Int, end: Date)?

    var body: some View {
        if let finished {
            QuickSessionSummary(item: item, startedAt: startedAt, endedAt: finished.end, minutes: finished.minutes,
                                rpe: Int(rpe), blocksDone: done.count,
                                totalBlocks: max(item.blocks.count, item.timedBlocks.count)) { dismiss() }
        } else {
            player
        }
    }

    private var player: some View {
        content
            .onAppear {
                WatchWorkoutLauncher.start(HealthService.activityType(forProtocolId: item.id))
                WatchSessionBridge.shared.push(state: WatchWorkoutState(
                    workoutLabel: item.title, exerciseName: "Guided session", setNumber: 0, totalSets: 0,
                    targetSummary: "\(item.durationMinutes) min", restEndsEpoch: nil, isActive: true))
            }
            .onDisappear { WatchSessionBridge.shared.push(state: .idle) }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                HStack {
                    MonoLabel(text: item.category.rawValue, color: MonoColor.primary)
                    Spacer()
                    Button { confirmDiscard = true } label: {
                        Image(systemName: "xmark").foregroundStyle(MonoColor.secondary)
                            .frame(width: 44, height: 44).background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                    .buttonStyle(.plain).accessibilityLabel("Discard session")
                }
                MonoHeading(text: item.title, size: MonoTypeSize.display3)
                TimelineView(.periodic(from: startedAt, by: 1)) { ctx in
                    Text(Self.clock(ctx.date.timeIntervalSince(startedAt)))
                        .font(MonoFont.display(MonoTypeSize.display1)).foregroundStyle(MonoColor.textPrimary)
                        .monospacedDigit()
                }
                if !item.timedBlocks.isEmpty {
                    GuidedTimerView(blocks: item.timedBlocks, completed: $done)
                } else {
                ForEach(Array(item.blocks.enumerated()), id: \.offset) { idx, block in
                    Button { toggle(idx) } label: {
                        HStack(spacing: MonoSpacing.s12) {
                            Image(systemName: done.contains(idx) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(done.contains(idx) ? MonoColor.primary : MonoColor.secondary)
                            Text(block).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                            Spacer()
                        }
                        .padding(MonoSpacing.s12).background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                }
                MonoLabel(text: "How hard was it? RPE \(Int(rpe))", color: MonoColor.secondary)
                Slider(value: $rpe, in: 1...10, step: 1).tint(MonoColor.primary)
                PrimaryButton(title: "Finish & save") { save() }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
        .confirmationDialog("Discard this session?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { dismiss() }
        }
    }

    private func toggle(_ idx: Int) {
        if done.contains(idx) { done.remove(idx) } else { done.insert(idx) }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func save() {
        let end = Date.now
        let minutes = max(1, Int((end.timeIntervalSince(startedAt) / 60).rounded()))
        // Also a WorkoutLog, so it counts as today's training (recent sessions, weekly target, history).
        context.insert(WorkoutLog(sessionLabel: item.title, startedAt: startedAt, endedAt: end, sets: []))
        context.insert(QuickSessionLog(
            protocolId: item.id, title: item.title, category: item.category.rawValue,
            startedAt: startedAt, durationMinutes: minutes, rpe: rpe,
            completedBlocks: done.count, totalBlocks: max(item.blocks.count, item.timedBlocks.count)
        ))
        try? context.save()
        Task { await AuthManager.shared.syncNow(in: context) }
        let (id, start) = (item.id, startedAt)
        if !(WatchWorkoutLauncher.watchRecords && WatchSessionBridge.shared.watchRecording) {
            Task { await HealthService.shared.saveWorkout(protocolId: id, start: start, end: .now) }
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        WatchSessionBridge.shared.push(state: .idle) // ends the watch workout
        finished = (minutes, end)
    }

    nonisolated static func clock(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
