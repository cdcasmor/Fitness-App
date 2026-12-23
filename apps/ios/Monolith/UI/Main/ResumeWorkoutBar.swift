import DesignSystem
import SwiftUI

/// "Workout in progress" bar shown above the tab bar while an unfinished workout is saved.
struct ResumeWorkoutBar: View {
    let snapshot: ActiveSessionSnapshot
    let onDiscard: () -> Void
    let onResume: () -> Void

    private var setsDone: Int {
        snapshot.exercises.filter { !$0.skipped }.reduce(0) { $0 + $1.sets.filter(\.done).count }
    }

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                MonoLabel(text: "WORKOUT IN PROGRESS", color: MonoColor.primary)
                Text("\(snapshot.label) · \(setsDone) SETS DONE")
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
            }
            Spacer()
            Button("DISCARD", action: onDiscard)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
            Button("RESUME", action: onResume)
                .font(MonoFont.mono(MonoTypeSize.label2))
                .foregroundStyle(MonoColor.onPrimary)
                .padding(.horizontal, MonoSpacing.s12)
                .padding(.vertical, MonoSpacing.s8)
                .background(MonoColor.primary)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s8)
        .background(MonoColor.bgBase)
    }
}
