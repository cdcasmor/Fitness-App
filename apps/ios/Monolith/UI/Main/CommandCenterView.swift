import DesignSystem
import SwiftData
import SwiftUI

/// Command Center (F-05): readiness, coach suggestion, today's workout, cadence, fuel, body, recent logs.
struct CommandCenterView: View {
    @Bindable var profile: Profile
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var foodEntries: [FoodEntry]
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @State private var showBodyCompFlow = false
    @State private var stepsToday: Int?
    private var todayIndex: Int { ExerciseEncyclopedia.todaySessionIndex(for: profile) }
    private var todayExerciseCount: Int {
        let count = planned.filter { $0.weekNumber == profile.week && $0.sessionIndex == todayIndex }.count
        return count > 0 ? count : ProgramSchedule.session(todayIndex).exerciseIds.count
    }
    private var trainedThisWeek: Set<Int> { GreetingHeader.trainedDays(logs.map(\.startedAt), calendar: calendar) }
    private var doneThisWeek: Int { trainedThisWeek.count }
    private var sessionLabel: String { ProgramSchedule.label(todayIndex) }
    private var calendar: Calendar { NutritionDays.calendar(profile.timeZone) }

    private var todayFood: [FoodEntry] { foodEntries.filter { calendar.isDateInToday($0.loggedAt) } }

    private var metabolicSummary: CommandCenterMetrics.MetabolicSummary {
        CommandCenterMetrics.metabolicSummary(
            kcal: todayFood.reduce(0) { $0 + $1.kcal },
            proteinG: todayFood.reduce(0) { $0 + $1.proteinG },
            carbsG: todayFood.reduce(0) { $0 + $1.carbsG },
            fatG: todayFood.reduce(0) { $0 + $1.fatG },
            kcalTarget: profile.kcalTarget,
            proteinTargetG: profile.proteinTargetG,
            carbsTargetG: profile.carbsTargetG,
            fatTargetG: profile.fatTargetG
        )
    }

    var body: some View {
        // Design rule (CONVENTIONS, 18 Dec): Today is five blocks: rings, workout, coach, fuel, body.
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                TabHeader(label: "Week \(profile.week) of 6" + (profile.week == 6 ? " · Deload" : ""),
                          title: greeting, profile: profile)
                TodayRingsCard(rings: rings, trainedDays: trainedThisWeek, streakWeeks: streakWeeks)

                HStack {
                    sectionLabel("Today's workout")
                    Spacer()
                    NavigationLink { ProgramOverviewView(profile: profile) } label: {
                        MonoLabel(text: "Your program →", color: MonoColor.primary)
                    }
                    .buttonStyle(.plain)
                }
                NavigationLink {
                    WorkoutDetailView(profile: profile, sessionIndex: todayIndex)
                } label: {
                    TodayWorkoutHeroCard(
                        sessionLabel: sessionLabel,
                        goalTag: CommandCenterMetrics.shortGoalTag(for: profile.goal),
                        phaseTag: CommandCenterMetrics.phaseTag(week: profile.week),
                        week: profile.week,
                        exerciseCount: todayExerciseCount
                    )
                }
                .buttonStyle(.plain)
                ReadinessSection(logs: logs, compact: true)
                SecondPlanTodayCard(profile: profile)

                CoachSlot(profile: profile, logs: logs)

                DashboardFuelSection(profile: profile, entries: foodEntries.map { ($0.loggedAt, $0.kcal) },
                                     calendar: calendar, today: MetabolicAdherenceCard(summary: metabolicSummary))

                sectionLabel("Body")
                NavigationLink { BodyView(profile: profile) } label: {
                    BodyTrackerCard(ratePctBw: profile.weeklyRatePctBw)
                }
                .buttonStyle(.plain)
                .overlay(alignment: .topTrailing) {
                    ProgressPhotoButton { showBodyCompFlow = true }.padding(MonoSpacing.s8).id(showBodyCompFlow)
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .task { if HealthService.shared.isConnected { stepsToday = await HealthService.shared.stepsToday() } }
        .onAppear {
            WorkoutLiveActivityManager.syncHomeWidget(profile: profile, logDates: logs.map(\.startedAt),
                                                     readiness: HealthService.shared.result?.score)
            WidgetSync.daily(profile: profile, food: foodEntries, logDates: logs.map(\.startedAt))
        }
        .fullScreenCover(isPresented: $showBodyCompFlow) {
            BodyCompFlowView(week: profile.week, weightKg: profile.weightKg) {
                showBodyCompFlow = false
            }
        }
    }

    private var greeting: String {
        let first = profile.displayName.split(separator: " ").first.map(String.init) ?? ""
        return first.isEmpty ? "Today" : "Hi \(first)"
    }

    private var rings: [TodayRings.Ring] {
        TodayRings.rings(
            trainedToday: logs.contains { calendar.isDateInToday($0.startedAt) },
            sessionsThisWeek: doneThisWeek, daysPerWeek: profile.daysPerWeek,
            proteinG: todayFood.reduce(0) { $0 + $1.proteinG }, proteinTargetG: profile.proteinTargetG,
            steps: stepsToday, stepsGoal: profile.dailySteps,
            sleepMinutes: HealthService.shared.isConnected ? HealthService.shared.sleepMinutesToday : nil)
    }

    private var streakWeeks: Int {
        TodayRings.weekStreak(sessionDates: logs.map(\.startedAt), daysPerWeek: profile.daysPerWeek)
    }

    private func sectionLabel(_ title: String) -> some View {
        MonoLabel(text: title, color: MonoColor.secondary)
    }
}
