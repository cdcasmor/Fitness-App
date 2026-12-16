import DesignSystem
import SwiftUI

/// Library: the rest of this week's sessions after today's (Cesar, 16 Dec). Tap to preview;
/// the preview's ••• menu can make it today's workout.
struct UpNextRow: View {
    @Bindable var profile: Profile
    let trainedThisWeek: Int

    var body: some View {
        let next = ScheduleNav.upNext(completed: profile.completedSessions, count: ProgramTemplate.sessions.count,
                                      daysPerWeek: profile.daysPerWeek, doneThisWeek: trainedThisWeek)
        if !next.isEmpty {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                Text("Up next this week").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: MonoSpacing.s8) {
                        ForEach(Array(next.enumerated()), id: \.offset) { pos, idx in
                            NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: idx) } label: { card(idx, pos: pos) }
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func card(_ idx: Int, pos: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(pos == 0 ? "Next" : "Then").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
            Text(ProgramTemplate.label(sessionIndex: idx)).font(MonoFont.display(MonoTypeSize.headline2))
                .foregroundStyle(MonoColor.textPrimary)
            Text("\(ProgramTemplate.sessions[idx].slots.count) exercises").font(MonoFont.body(MonoTypeSize.label2))
                .foregroundStyle(MonoColor.secondary)
        }
        .padding(MonoSpacing.s12)
        .frame(width: 150, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
