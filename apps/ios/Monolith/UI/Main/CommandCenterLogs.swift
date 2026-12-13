import DesignSystem
import SwiftUI

/// Recent session row and full past-workout log viewer for Command Center.
struct LogRow: View {
    let log: WorkoutLog

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(log.sessionLabel)
                    .font(MonoFont.display(MonoTypeSize.title))
                    .foregroundStyle(MonoColor.textPrimary)
                MonoLabel(text: log.endedAt.formatted(date: .abbreviated, time: .shortened))
            }
            Spacer()
            MonoLabel(
                text: "\(log.sets.count) SETS · \(Format.kg(log.sets.reduce(0) { $0 + $1.loadKg * Double($1.reps) })) KG",
                color: MonoColor.primary
            )
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}

/// Past workout detail: every logged set and the check-in answers.
struct WorkoutLogDetailView: View {
    let log: WorkoutLog

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoHeading(text: log.sessionLabel)
                MonoLabel(text: log.endedAt.formatted(date: .complete, time: .shortened))
                ForEach(Array(log.sets.enumerated()), id: \.offset) { _, s in
                    HStack {
                        Text(ExerciseCatalog.exercise(s.exerciseId)?.name.uppercased() ?? s.exerciseId)
                            .font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
                        Spacer()
                        MonoLabel(text: "\(Format.kg(s.loadKg)) KG × \(s.reps) @ \(Format.kg(s.rpe))")
                    }
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceContainer)
                }
                if let d = log.difficultyRaw { MonoLabel(text: "DIFFICULTY: \(d.uppercased())", color: MonoColor.primary) }
                if let s = log.sorenessRaw { MonoLabel(text: "SORENESS: \(s.uppercased())") }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}
