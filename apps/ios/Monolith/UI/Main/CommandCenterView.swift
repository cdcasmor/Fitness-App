import DesignSystem
import SwiftData
import SwiftUI

/// Command Center (F-05): readiness dial, today's workout hero, week cadence, metabolic adherence,
/// body composition tracker, and recent session logs.
struct CommandCenterView: View {
    @Bindable var profile: Profile
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var foodEntries: [FoodEntry]
    @State private var activeModal: CommandCenterModal?
    @State private var showBodyCompFlow = false
    @State private var showMenu = false

    private var todayIndex: Int { profile.completedSessions % ProgramTemplate.sessions.count }
    private var doneThisWeek: Int { profile.completedSessions % max(1, profile.daysPerWeek) }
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
            completedThisWeek: doneThisWeek,
            daysPerWeek: profile.daysPerWeek,
            todayWeekday: calendar.component(.weekday, from: .now)
        )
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
                sectionLabel("01. READINESS // TELEMETRY")
                ReadinessDialCard(state: .disconnected) { activeModal = .healthKit }

                sectionLabel("02. TODAY'S WORKOUT")
                NavigationLink {
                    WorkoutDetailView(profile: profile, sessionIndex: todayIndex)
                } label: {
                    TodayWorkoutHeroCard(
                        sessionLabel: sessionLabel,
                        goalTag: CommandCenterMetrics.shortGoalTag(for: profile.goal),
                        phaseTag: CommandCenterMetrics.phaseTag(week: profile.week),
                        week: profile.week,
                        exerciseCount: ProgramTemplate.sessions[todayIndex].slots.count
                    )
                }
                .buttonStyle(.plain)

                sectionLabel("03. WEEKLY CADENCE")
                WeekCadenceCard(segments: weekSegments, completedCount: doneThisWeek, daysPerWeek: profile.daysPerWeek)

                sectionLabel("04. METABOLIC ADHERENCE")
                MetabolicAdherenceCard(summary: metabolicSummary)

                sectionLabel("05. BODY COMPOSITION")
                BodyCompTrackerCard { showBodyCompFlow = true }

                sectionLabel("06. RECENT SESSIONS")
                recentSessions
            }
            .padding(MonoSpacing.s16)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            CommandCenterTopBar(
                initials: initials,
                onMenuTap: { showMenu = true },
                onAvatarTap: { showMenu = true }
            )
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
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
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(
                text: "COMMAND CENTER // WEEK \(profile.week) OF 6" + (profile.week == 6 ? " · DELOAD" : ""),
                color: MonoColor.primary
            )
            MonoHeading(
                text: profile.displayName.isEmpty ? "Ready" : "Ready, \(profile.displayName)",
                size: MonoTypeSize.display2
            )
        }
    }

    @ViewBuilder
    private var recentSessions: some View {
        if logs.isEmpty {
            Text("No sessions yet. Launch today's workout above to record your first log.")
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)
                .padding(MonoSpacing.s12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(MonoColor.surfaceLow)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
        case .healthKit: "HEALTHKIT // M5"
        case .bodyComp: "BODY COMP // M6"
        case .systemStatus: "SYSTEM // ACTIVE BLOCK"
        }
    }

    var title: String {
        switch self {
        case .healthKit: "Connect Apple Health"
        case .bodyComp: "Body Composition"
        case .systemStatus: "Athlete Telemetry"
        }
    }

    func detail(for profile: Profile) -> String {
        switch self {
        case .healthKit:
            "Apple Health biometric sync (HRV, sleep arc, resting HR, and strain) powers the Readiness Engine in M5. Until then, your training loads progress from logged RPE."
        case .bodyComp:
            "Progress photo capture and smoothed body-fat tracking with DEXA / scan anchors arrive in M6. Photos stay private and never leave your account."
        case .systemStatus:
            "Goal: \(profile.goal.label)\nBlock: Week \(profile.week) of 6 (\(profile.daysPerWeek) days/wk)\nCompleted sessions: \(profile.completedSessions)"
        }
    }

    var footer: String {
        switch self {
        case .healthKit: "NSOD V1 ACTIVE · BIOMETRIC RF ARRIVES IN M5"
        case .bodyComp: "PRIVATE URL-PASS PIPELINE · SHIPS IN M6"
        case .systemStatus: "ALL DATA STORED ON DEVICE"
        }
    }
}
