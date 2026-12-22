import DesignSystem
import SwiftData
import SwiftUI

/// The program you're on, any time (tester request, 18 Dec): the split and why it fits, where you are in the
/// 6-week block, weekly sets, and every session. Opened from Library and Today. Read-only; a session opens its
/// workout detail. Changing the program stays in Library › Change my program.
struct ProgramOverviewView: View {
    @Bindable var profile: Profile
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @Query(sort: [SortDescriptor(\TrainingProgram.createdAt, order: .reverse)]) private var programs: [TrainingProgram]

    private var summary: ProgramRationale.Summary {
        ProgramRationale.summary(planned: planned, profile: profile, program: programs.first)
    }
    private var nextIndex: Int { ExerciseEncyclopedia.todaySessionIndex(for: profile) }
    private var progress: BlockProgress {
        BlockProgress(profile: profile)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                ProgramSummaryCards(summary: summary, goal: profile.goal)
                    .accessibilityElement(children: .contain)
                progressCard
                TrainingDaysCard(profile: profile)
                ForEach(summary.sessions, id: \.label) { session in
                    let index = session.rows.first?.sessionIndex ?? 0
                    NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: index) } label: {
                        ProgramCard(title: session.label, tag: index == nextIndex ? "UP NEXT" : nil) {
                            ForEach(session.rows, id: \.order) { row in
                                HStack {
                                    Text(row.name).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                                    Spacer()
                                    Text("\(row.sets) × \(row.repMin)–\(row.repMax)")
                                        .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                Text("To change the split, days or equipment, use Library › ••• › Change my program.")
                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .navigationTitle("Your program")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var progressCard: some View {
        ProgramCard(title: "6-week block", tag: progress.isDeload ? "DELOAD WEEK" : nil) {
            Text("Week \(progress.week) of \(BlockProgress.weeks) · \(progress.done) of \(progress.total) sessions")
                .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            ProgressView(value: progress.fraction).tint(MonoColor.primary)
                .accessibilityLabel("\(progress.done) of \(progress.total) sessions done")
            Text("Effort rises each week, then week 6 recovers. RPE is how hard a set feels: 10 means no reps left, 8 means 2 left \"in reserve\".")
                .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, MonoSpacing.s4)
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                ForEach(summary.weekPlan, id: \.week) { item in
                    let isCurrent = item.week == progress.week
                    HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s8) {
                        Text("W\(item.week)")
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(isCurrent ? MonoColor.primary : MonoColor.secondary)
                            .frame(width: 24, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(item.phase)
                                    .font(MonoFont.body(MonoTypeSize.label1).weight(isCurrent ? .semibold : .regular))
                                    .foregroundStyle(isCurrent ? MonoColor.textPrimary : MonoColor.secondary)
                                Spacer()
                                Text(item.rpeRange)
                                    .font(MonoFont.mono(MonoTypeSize.label3))
                                    .foregroundStyle(item.isDeload || isCurrent ? MonoColor.primary : MonoColor.secondary)
                            }
                            Text(item.focus)
                                .font(MonoFont.body(MonoTypeSize.label2))
                                .foregroundStyle(MonoColor.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, MonoSpacing.s8)
        }
    }
}

/// Where the lifter is in the 6-week block, from completed sessions (same week as `Mesocycle.week`). Pure.
struct BlockProgress: Equatable {
    static let weeks = 6
    let week: Int
    let done: Int
    let total: Int

    init(completedSessions: Int, daysPerWeek: Int) {
        let perWeek = max(1, daysPerWeek)
        total = perWeek * Self.weeks
        done = max(0, completedSessions) % total
        week = Mesocycle.week(completedSessions: completedSessions, daysPerWeek: daysPerWeek)
    }

    /// On the real-day schedule: earlier weeks plus what is done this week. Dropped sessions aren't "done".
    init(schedule: TrainingWeek) {
        total = schedule.perWeek * Self.weeks
        done = min(total, (schedule.week - 1) * schedule.perWeek + schedule.done.count)
        week = schedule.week
    }

    init(profile: Profile) {
        if let schedule = ScheduleStore.shared.week(for: profile) {
            self.init(schedule: schedule)
        } else {
            self.init(completedSessions: profile.completedSessions, daysPerWeek: profile.daysPerWeek)
        }
    }

    var fraction: Double { Double(done) / Double(total) }
    var isDeload: Bool { week == Self.weeks }
}
