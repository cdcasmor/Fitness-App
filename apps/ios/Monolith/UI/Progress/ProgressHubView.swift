import DesignSystem
import SwiftData
import SwiftUI

/// Progress tab (approved 18 Dec): "am I improving?" Home for body, weekly insights and history
/// (nutrition consistency lives in Fuel, 22 Dec), which used to be spread over Today and Nutrition. Strength, milestones and the monthly recap
/// slot in at the top as they ship. Sections only appear once they have something to show.
struct ProgressHubView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) var logs: [WorkoutLog]
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) var foodEntries: [FoodEntry]
    @State private var checkIn: BodyCheckIn?
    @State private var monthly = false

    private var weeklySnapshot: WeeklyInsightsMetrics.Snapshot {
        WeeklyInsightsMetrics.compute(profile: profile, logs: logs, foodEntries: foodEntries)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                TabHeader(label: "Week \(profile.week) of 6", title: "Progress", profile: profile)

                if !logs.isEmpty { weekOrMonth }

                let lifts = StrengthProgress.lifts(records: records, lookup: StrengthProgress.catalogLookup)
                if !lifts.isEmpty {
                    HStack {
                        section("Strength")
                        Spacer()
                        NavigationLink {
                            StrengthProgressView(lifts: lifts, prs: StrengthProgress.recentPRs(records: records, lookup: StrengthProgress.catalogLookup))
                        } label: { MonoLabel(text: "All lifts & PRs →", color: MonoColor.primary) }
                        .buttonStyle(.plain)
                    }
                    ForEach(lifts.prefix(3)) { lift in
                        NavigationLink {
                            ScrollView { ExerciseHistoryCard(exerciseName: lift.name, history: lift.history).padding(MonoSpacing.s16) }
                                .monoScreen().navigationTitle(lift.name).navigationBarTitleDisplayMode(.inline)
                        } label: { StrengthLiftRow(lift: lift) }
                        .buttonStyle(.plain)
                    }
                }

                let ms = Milestones.recentAndNext(milestones)
                if !ms.recent.isEmpty || ms.next != nil {
                    section("Milestones")
                    MilestonesSection(recent: ms.recent, next: ms.next)
                }

                section("Body")
                NavigationLink { BodyView(profile: profile) } label: {
                    BodyTrackerCard(ratePctBw: profile.weeklyRatePctBw)
                }
                .buttonStyle(.plain)

                HStack {
                    section("Workouts")
                    Spacer()
                    if !logs.isEmpty {
                        NavigationLink { HistoryView() } label: { MonoLabel(text: "All history →", color: MonoColor.primary) }
                            .buttonStyle(.plain)
                    }
                }
                if logs.isEmpty {
                    Text("Your finished workouts appear here. Start today's session from Today or Train.")
                        .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                } else {
                    ForEach(logs.prefix(5)) { log in
                        NavigationLink { WorkoutLogDetailView(log: log) } label: { LogRow(log: log) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(MonoSpacing.s16)
            .padding(.bottom, MonoFabLabel.scrollClearance)
            }
            checkInFab
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .bodyCheckInSheets($checkIn, profile: profile, context: context)
    }

    /// This week and this month share the top slot with a toggle (owner, 22 Dec).
    @ViewBuilder private var weekOrMonth: some View {
        HStack {
            section(monthly ? "This month" : showsLastWeek ? "Last week" : "This week")
            Spacer()
            DayWeekToggle(weekly: $monthly, first: "Week", second: "Month")
        }
        if monthly {
            if let recap = monthlyRecap {
                MonthlyRecapCard(recap: recap)
            } else {
                Text("Your month in numbers appears once this month has a workout.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }
        } else {
            NavigationLink { WeeklyInsightsView(snapshot: weeklySnapshot) } label: {
                WeeklyInsightsCard(snapshot: weeklySnapshot)
            }
            .buttonStyle(.plain)
        }
    }

    /// Until this week has its first workout, the review is last week's.
    private var showsLastWeek: Bool {
        guard let week = ScheduleStore.shared.week(for: profile) else { return false }
        return week.done.isEmpty && (week.previous?.done ?? 0) > 0
    }

    private var checkInFab: some View {
        QuickActionButton(actions: BodyCheckIn.actions { checkIn = $0 }, accessibilityLabel: "Add body check-in") {
            MonoFabLabel()
        }
        .padding(MonoSpacing.s16)
    }

    private func section(_ title: String) -> some View { MonoLabel(text: title, color: MonoColor.secondary) }
}
