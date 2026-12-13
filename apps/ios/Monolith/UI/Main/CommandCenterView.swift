import DesignSystem
import SwiftData
import SwiftUI

/// Command Center (F-05): today's session, week progress, history; readiness and body comp land in M5/M6.
struct CommandCenterView: View {
    @Bindable var profile: Profile
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]

    private var todayIndex: Int { profile.completedSessions % ProgramTemplate.sessions.count }
    private var doneThisWeek: Int { profile.completedSessions % max(1, profile.daysPerWeek) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: "COMMAND CENTER // WEEK \(profile.week) OF 6" + (profile.week == 6 ? " · DELOAD" : ""),
                          color: MonoColor.primary)
                MonoHeading(text: profile.displayName.isEmpty ? "Ready" : "Ready, \(profile.displayName)",
                            size: MonoTypeSize.display2)
                NavigationLink {
                    WorkoutDetailView(profile: profile, sessionIndex: todayIndex)
                } label: {
                    VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                        MonoLabel(text: "TODAY'S WORKOUT")
                        Text(ProgramTemplate.label(sessionIndex: todayIndex))
                            .font(MonoFont.display(MonoTypeSize.display3)).foregroundStyle(MonoColor.textPrimary)
                        MonoLabel(text: "\(profile.goal.label) · \(ProgramTemplate.sessions[todayIndex].slots.count) EXERCISES · TAP TO OPEN",
                                  color: MonoColor.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).monoCard()
                }
                weekProgress
                ComingCard(title: "READINESS", detail: "HRV, sleep and effort combine into a daily readiness score and auto-deloads.",
                           milestone: "M5")
                ComingCard(title: "BODY COMPOSITION", detail: "Photo-based body-fat tracking with scan anchors.",
                           milestone: "M6")
                MonoLabel(text: "RECENT SESSIONS")
                if logs.isEmpty {
                    Text("No sessions yet. Your first workout is above.")
                        .font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
                }
                ForEach(logs.prefix(5)) { log in
                    NavigationLink { WorkoutLogDetailView(log: log) } label: { LogRow(log: log) }
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }

    private var weekProgress: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "THIS WEEK · \(doneThisWeek) OF \(profile.daysPerWeek) SESSIONS")
            HStack(spacing: MonoSpacing.s4) {
                ForEach(0..<profile.daysPerWeek, id: \.self) { i in
                    Rectangle().fill(i < doneThisWeek ? MonoColor.primary : MonoColor.surfaceHighest)
                        .frame(height: 8)
                }
            }
        }
        .monoCard()
    }
}

struct LogRow: View {
    let log: WorkoutLog
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(log.sessionLabel).font(MonoFont.display(MonoTypeSize.title)).foregroundStyle(MonoColor.textPrimary)
                MonoLabel(text: log.endedAt.formatted(date: .abbreviated, time: .shortened))
            }
            Spacer()
            MonoLabel(text: "\(log.sets.count) SETS · \(Format.kg(log.sets.reduce(0) { $0 + $1.loadKg * Double($1.reps) })) KG",
                      color: MonoColor.primary)
        }
        .monoCard()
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
                }
                if let d = log.difficultyRaw { MonoLabel(text: "DIFFICULTY: \(d.uppercased())", color: MonoColor.primary) }
                if let s = log.sorenessRaw { MonoLabel(text: "SORENESS: \(s.uppercased())") }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
    }
}
