import DesignSystem
import SwiftData
import SwiftUI

/// Command Center (F-05): readiness dial, today's workout hero, week cadence, metabolic adherence,
/// body composition tracker, and recent session logs.
struct CommandCenterView: View {
    @Bindable var profile: Profile
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var foodEntries: [FoodEntry]
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @State private var activeModal: CommandCenterModal?
    @State private var showBodyCompFlow = false
    @State private var showMenu = false
    @State private var fuelWeekly = false

    private var todayIndex: Int { ExerciseEncyclopedia.todaySessionIndex(for: profile) }
    private var todayExerciseCount: Int {
        let count = planned.filter { $0.weekNumber == profile.week && $0.sessionIndex == todayIndex }.count
        return count > 0 ? count : ProgramTemplate.sessions[todayIndex].slots.count
    }
    private var trainedThisWeek: Set<Int> { GreetingHeader.trainedDays(logs.map(\.startedAt), calendar: calendar) }
    private var doneThisWeek: Int { trainedThisWeek.count }
    private var sessionLabel: String { ProgramTemplate.label(sessionIndex: todayIndex) }
    private var calendar: Calendar { NutritionDays.calendar(profile.timeZone) }

    private var todayFood: [FoodEntry] {
        foodEntries.filter { calendar.isDateInToday($0.loggedAt) }
    }

    private var metabolicSummary: CommandCenterMetrics.MetabolicSummary {
        CommandCenterMetrics.metabolicSummary(
            kcal: todayFood.reduce(0) { $0 + $1.kcal },
            proteinG: todayFood.reduce(0) { $0 + $1.proteinG },
            carbsG: todayFood.reduce(0) { $0 + $1.carbsG },
            fatG: todayFood.reduce(0) { $0 + $1.fatG },
            kcalTarget: profile.kcalTarget,
            proteinTargetG: profile.proteinTargetG
        )
    }

    private var weekSegments: [CommandCenterMetrics.DaySegment] {
        CommandCenterMetrics.weekSegments(
            trainedDays: trainedThisWeek,
            daysPerWeek: profile.daysPerWeek,
            todayWeekday: calendar.component(.weekday, from: .now)
        )
    }

    private var weeklySnapshot: WeeklyInsightsMetrics.Snapshot {
        WeeklyInsightsMetrics.compute(profile: profile, logs: logs, foodEntries: foodEntries)
    }

    private var initials: String {
        let trimmed = profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "M" }
        return String(first).uppercased()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                headerBanner
                sectionLabel("Today's workout")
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
                SecondPlanTodayCard(profile: profile)
                ReadinessSection(logs: logs)

                sectionLabel("Weekly cadence")
                WeekCadenceCard(segments: weekSegments, completedCount: doneThisWeek, daysPerWeek: profile.daysPerWeek)

                sectionLabel("Weekly insights")
                NavigationLink { WeeklyInsightsView(snapshot: weeklySnapshot) } label: {
                    WeeklyInsightsCard(snapshot: weeklySnapshot)
                }
                .buttonStyle(.plain)

                HStack {
                    sectionLabel("Metabolic adherence")
                    Spacer()
                    DayWeekToggle(weekly: $fuelWeekly)
                }
                if fuelWeekly {
                    FuelWeekCard(summary: NutritionWeek.summary(entries: foodEntries.map { ($0.loggedAt, $0.kcal) },
                                                                dailyTarget: profile.kcalTarget, calendar: calendar),
                                 dailyTarget: profile.kcalTarget)
                } else {
                    MetabolicAdherenceCard(summary: metabolicSummary)
                }

                sectionLabel("Body composition")
                BodyCompTrackerCard { showBodyCompFlow = true }

                HStack {
                    sectionLabel("Recent sessions")
                    Spacer()
                    NavigationLink { HistoryView() } label: {
                        MonoLabel(text: "ALL HISTORY →", color: MonoColor.primary)
                    }
                    .buttonStyle(.plain)
                }
                recentSessions
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { WorkoutLiveActivityManager.syncHomeWidget(profile: profile) }
        .sheet(item: $activeModal) { modal in
            CommandCenterInfoSheet(
                tag: modal.tag,
                title: modal.title,
                detail: modal.detail(for: profile),
                footer: modal.footer
            )
            .presentationDetents([.medium])
        }
        .fullScreenCover(isPresented: $showBodyCompFlow) {
            BodyCompFlowView(week: profile.week, weightKg: profile.weightKg) {
                showBodyCompFlow = false
            }
        }
        .sheet(isPresented: $showMenu) {
            AppMenuSheet(profile: profile)
                .presentationDetents([.medium, .large])
        }
    }

    private var headerBanner: some View {
        GreetingHeader(
            firstName: profile.displayName.split(separator: " ").first.map(String.init) ?? "",
            week: profile.week, todayLabel: sessionLabel.capitalized,
            trainedDays: trainedThisWeek
        )
    }

    @ViewBuilder
    private var recentSessions: some View {
        if logs.isEmpty {
            Text("No sessions yet. Launch today's workout above to record your first log.")
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)
                .padding(MonoSpacing.s16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        } else {
            ForEach(logs.prefix(5)) { log in
                NavigationLink { WorkoutLogDetailView(log: log) } label: { LogRow(log: log) }
                    .buttonStyle(.plain)
            }
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        MonoLabel(text: title, color: MonoColor.secondary)
    }
}

private enum CommandCenterModal: String, Identifiable {
    case healthKit, bodyComp, systemStatus
    var id: String { rawValue }

    var tag: String {
        switch self {
        case .healthKit: "Apple Health"
        case .bodyComp: "Body composition"
        case .systemStatus: "Active block"
        }
    }

    var title: String {
        switch self {
        case .healthKit: "Connect Apple Health"
        case .bodyComp: "Body Composition"
        case .systemStatus: "Your Training Block"
        }
    }

    func detail(for profile: Profile) -> String {
        switch self {
        case .healthKit:
            "Apple Health connects HRV, sleep, resting heart rate, and strain to calculate your daily readiness score. Until then, your training loads progress from your logged RPE."
        case .bodyComp:
            "Progress photo tracking and smoothed body-fat trends with optional DEXA or InBody scan anchors are coming soon. Photos stay private."
        case .systemStatus:
            "Goal: \(profile.goal.label)\nBlock: Week \(profile.week) of 6 (\(profile.daysPerWeek) days/wk)\nCompleted sessions: \(profile.completedSessions)"
        }
    }

    var footer: String {
        switch self {
        case .healthKit: "Progression currently runs from your logged RPE."
        case .bodyComp: "Coming soon"
        case .systemStatus: "Stored privately on this device"
        }
    }
}
