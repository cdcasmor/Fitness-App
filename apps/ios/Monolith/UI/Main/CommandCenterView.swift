import DesignSystem
import SwiftData
import SwiftUI

/// Command Center (F-05): readiness, coach suggestion, today's workout, cadence, fuel, body, recent logs.
struct CommandCenterView: View {
    @Bindable var profile: Profile
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var foodEntries: [FoodEntry]
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @State private var checkIn: BodyCheckIn?
    @State private var showMealPhoto = false
    @Environment(\.modelContext) private var context
    @State private var stepsToday: Int?
    @State private var showReadiness = false
    private let health = HealthService.shared
    private var todayIndex: Int { ExerciseEncyclopedia.todaySessionIndex(for: profile) }
    private var todayExerciseCount: Int {
        let count = planned.filter { $0.weekNumber == profile.trainingWeek && $0.sessionIndex == todayIndex }.count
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
                TabHeader(label: "Week \(profile.week) of 6" + (profile.week == 6 ? " · Deload" : "")
                              + (ScheduleStore.shared.week(for: profile).map { " · \($0.countText)" } ?? ""),
                          title: greeting, profile: profile)
                TodayRingsCard(rings: rings, trainedDays: trainedThisWeek, streakWeeks: streakWeeks,
                               onReadinessTap: health.isConnected ? { showReadiness = true } : nil)
                if health.isAvailable && !health.isConnected {
                    ConnectHealthRow { Task { await health.connect(); await refreshHealth() } }
                }

                HStack {
                    sectionLabel("Today's workout")
                    Spacer()
                    NavigationLink { ProgramOverviewView(profile: profile) } label: {
                        MonoLabel(text: "Your program →", color: MonoColor.primary)
                    }
                    .buttonStyle(.plain)
                }
                TodayScheduleSection(profile: profile) { NavigationLink {
                    WorkoutDetailView(profile: profile, sessionIndex: todayIndex)
                } label: {
                    TodayWorkoutHeroCard(
                        sessionLabel: sessionLabel,
                        goalTag: CommandCenterMetrics.shortGoalTag(for: profile.goal),
                        phaseTag: CommandCenterMetrics.phaseTag(week: profile.trainingWeek),
                        week: profile.trainingWeek,
                        exerciseCount: todayExerciseCount
                    )
                }
                .buttonStyle(.plain) }
                SecondPlanTodayCard(profile: profile)

                CoachSlot(profile: profile, logs: logs)

                DashboardFuelSection(profile: profile, entries: foodEntries.map { ($0.loggedAt, $0.kcal) },
                                     calendar: calendar, today: MetabolicAdherenceCard(summary: metabolicSummary))

                sectionLabel("Body")
                NavigationLink { BodyView(profile: profile) } label: {
                    BodyTrackerCard(ratePctBw: profile.weeklyRatePctBw, reservesActionSpace: true)
                }
                .buttonStyle(.plain)
                .overlay(alignment: .topTrailing) {
                    QuickActionButton(actions: photoActions, accessibilityLabel: "Photo check-ins") {
                        MonoFabLabel(systemImage: "camera.fill", size: 44)
                    }
                    .padding(MonoSpacing.s8)
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .task { await refreshHealth() }
        .sheet(isPresented: $showReadiness) { ReadinessDetailView() }
        .onAppear {
            WorkoutLiveActivityManager.syncHomeWidget(profile: profile, logDates: logs.map(\.startedAt),
                                                     readiness: HealthService.shared.result?.score)
            WidgetSync.daily(profile: profile, food: foodEntries, logDates: logs.map(\.startedAt))
        }
        .bodyCheckInSheets($checkIn, profile: profile, context: context)
        .cameraFirst($showMealPhoto, title: "MEAL PHOTO") { photo in
            AiFoodSheet(units: profile.units, onConfirm: { context.insert($0) }, initialPhoto: photo)
        }
    }

    /// Today's body-card camera (owner, 22 Dec): every photo feature in one place.
    private var photoActions: [QuickAction] {
        let body = BodyCheckIn.actions { checkIn = $0 }
        return [QuickAction(id: "today-meal", title: "Log a meal", systemImage: "fork.knife",
                            subtitle: "Opens the camera · AI estimates the macros") { showMealPhoto = true }]
            + body.filter { $0.id != "body-manual" }.reversed()
    }

    /// Readiness and sleep feed the rings, so Today refreshes them itself (the readiness card is gone, M5).
    private func refreshHealth() async {
        guard health.isConnected else { return }
        await health.refreshReadiness(logs: logs)
        stepsToday = await health.stepsToday()
        WorkoutLiveActivityManager.syncHomeWidget(profile: profile, logDates: logs.map(\.startedAt),
                                                 readiness: health.result?.score)
    }

    private var greeting: String {
        let first = profile.displayName.split(separator: " ").first.map(String.init) ?? ""
        return first.isEmpty ? "Today" : "Hi \(first)"
    }

    private var rings: [TodayRings.Ring] {
        TodayRings.rings(
            readinessScore: health.isConnected ? health.result?.score : nil,
            proteinG: todayFood.reduce(0) { $0 + $1.proteinG }, proteinTargetG: profile.proteinTargetG,
            steps: stepsToday, stepsGoal: profile.dailySteps,
            sleepMinutes: health.isConnected ? health.sleepMinutesToday : nil)
    }

    private var streakWeeks: Int {
        TodayRings.weekStreak(sessionDates: logs.map(\.startedAt), daysPerWeek: profile.daysPerWeek)
    }

    private func sectionLabel(_ title: String) -> some View {
        MonoLabel(text: title, color: MonoColor.secondary)
    }
}
