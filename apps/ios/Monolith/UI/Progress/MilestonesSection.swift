import DesignSystem
import SwiftUI

/// Progress › Milestones: the last few reached (tap to share) and the next one with how far along you are.
struct MilestonesSection: View {
    let recent: [Milestones.Milestone]
    let next: Milestones.Milestone?
    @State private var sharing: Milestones.Milestone?

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            ForEach(recent) { m in
                Button { sharing = m } label: { row(m, trailing: m.ongoing ? "Active" : dateText(m)) }
                    .buttonStyle(.plain)
                    .accessibilityHint("Share this milestone")
            }
            if let next {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    row(next, trailing: "\(Int((next.progress * 100).rounded()))%", dimmed: true)
                    ProgressView(value: next.progress).tint(MonoColor.primary)
                }
            }
        }
        .sheet(item: $sharing) { m in
            VStack(spacing: MonoSpacing.s16) {
                let card = WorkoutShareCard(title: m.title, date: m.achievedAt ?? .now, stats: [("Milestone", m.detail)])
                card.scaleEffect(0.5).frame(width: 270, height: 480)
                ShareWorkoutButton(card: card)
            }
            .padding(MonoSpacing.s16)
            .presentationDetents([.large])
            .monoScreen()
        }
    }

    private func row(_ m: Milestones.Milestone, trailing: String, dimmed: Bool = false) -> some View {
        HStack(spacing: MonoSpacing.s12) {
            Image(systemName: m.symbol).font(.system(size: 18, weight: .semibold))
                .foregroundStyle(dimmed ? MonoColor.secondary : MonoColor.primary).frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(dimmed ? "Next: \(m.title)" : m.title).font(MonoFont.body(MonoTypeSize.label1).weight(.semibold))
                    .foregroundStyle(MonoColor.textPrimary)
                Text(m.detail).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            Text(trailing).font(MonoFont.tinyData()).foregroundStyle(MonoColor.secondary)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func dateText(_ m: Milestones.Milestone) -> String {
        m.achievedAt.map { $0.formatted(.dateTime.day().month(.abbreviated)) } ?? ""
    }
}
