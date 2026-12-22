import DesignSystem
import SwiftUI

/// M8: Horizontal workout carousel on the Train tab.
/// Direction: Completed (left) · Today (center, default) · Upcoming (right).
struct TrainWorkoutCarousel: View {
    @Bindable var profile: Profile
    let logs: [WorkoutLog]
    let planned: [PlannedExercise]

    @State private var selectedId: String = "today"

    private enum CardItem: Identifiable {
        case completed(WorkoutLog)
        case today(Int)
        case upcoming(offset: Int, sessionIndex: Int)

        var id: String {
            switch self {
            case .completed(let log): "completed-\(log.clientId.uuidString)"
            case .today: "today"
            case .upcoming(let offset, _): "upcoming-\(offset)"
            }
        }

        var headerTitle: String {
            switch self {
            case .completed: "Completed workout"
            case .today: "Today's workout"
            case .upcoming(let offset, _): offset == 1 ? "Up next" : "Upcoming"
            }
        }
    }

    private var todayIndex: Int { ExerciseEncyclopedia.todaySessionIndex(for: profile) }
    private var sessionCount: Int { max(1, ProgramSchedule.count) }

    private var items: [CardItem] {
        var list: [CardItem] = Array(logs.prefix(3).reversed()).map { .completed($0) }
        list.append(.today(todayIndex))
        let upcomingCount = min(3, max(1, sessionCount - 1))
        for offset in 1...upcomingCount {
            list.append(.upcoming(offset: offset, sessionIndex: upcomingIndex(offset)))
        }
        return list
    }

    private func upcomingIndex(_ offset: Int) -> Int {
        guard let week = ScheduleStore.shared.week(for: profile),
              let counter = week.upcoming(after: profile.completedSessions, limit: offset).last else { return (todayIndex + offset) % sessionCount }
        return counter % sessionCount
    }

    /// On a rest day the centre card is the next workout, not today's.
    private var trainsToday: Bool {
        guard let week = ScheduleStore.shared.week(for: profile) else { return true }
        return week.day(now: .now, calendar: NutritionDays.calendar(profile.timeZone)) == .train
    }

    private var currentItem: CardItem {
        items.first { $0.id == selectedId } ?? .today(todayIndex)
    }

    private func exerciseCount(for sessionIndex: Int) -> Int {
        let count = planned.filter { $0.weekNumber == profile.trainingWeek && $0.sessionIndex == sessionIndex }.count
        return count > 0 ? count : ProgramSchedule.session(sessionIndex).exerciseIds.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                MonoLabel(text: currentItem.id == "today" && !trainsToday ? "Next workout" : currentItem.headerTitle, color: MonoColor.secondary)
                Spacer()
                HStack(spacing: MonoSpacing.s4) {
                    ForEach(items) { item in
                        Circle()
                            .fill(item.id == selectedId ? MonoColor.primary : MonoColor.surfaceHighest)
                            .frame(width: item.id == "today" ? 7 : 5, height: item.id == "today" ? 7 : 5)
                    }
                }
                .accessibilityHidden(true)
            }

            TabView(selection: $selectedId) {
                ForEach(items) { item in
                    cardView(for: item)
                        .tag(item.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 204)
            .accessibilityAdjustableAction { direction in
                guard let idx = items.firstIndex(where: { $0.id == selectedId }) else { return }
                switch direction {
                case .increment:
                    if idx + 1 < items.count { selectedId = items[idx + 1].id }
                case .decrement:
                    if idx - 1 >= 0 { selectedId = items[idx - 1].id }
                @unknown default: break
                }
            }
        }
        .onAppear {
            if !items.contains(where: { $0.id == selectedId }) { selectedId = "today" }
        }
    }

    @ViewBuilder
    private func cardView(for item: CardItem) -> some View {
        switch item {
        case .completed(let log):
            let dateStr = log.endedAt.formatted(.dateTime.month(.abbreviated).day()).uppercased()
            NavigationLink { WorkoutLogDetailView(log: log) } label: {
                LibraryTodayHeroCard(
                    sessionLabel: log.sessionLabel,
                    week: log.weekNumber,
                    exerciseCount: 0,
                    badgeText: "COMPLETED",
                    secondaryBadge: dateStr,
                    subtitle: "\(log.sets.count) SETS LOGGED · TAP FOR SUMMARY",
                    highlighted: false
                )
            }
            .buttonStyle(.plain)

        case .today(let index):
            NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: index) } label: {
                LibraryTodayHeroCard(
                    sessionLabel: ProgramSchedule.label(index),
                    week: profile.trainingWeek,
                    exerciseCount: exerciseCount(for: index),
                    badgeText: trainsToday ? "TODAY'S WORKOUT" : "NEXT WORKOUT"
                )
            }
            .buttonStyle(.plain)

        case .upcoming(let offset, let index):
            NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: index) } label: {
                LibraryTodayHeroCard(
                    sessionLabel: ProgramSchedule.label(index),
                    week: profile.trainingWeek,
                    exerciseCount: exerciseCount(for: index),
                    badgeText: offset == 1 ? "NEXT UP" : "UPCOMING",
                    secondaryBadge: String(format: "WEEK %02d", profile.trainingWeek),
                    subtitle: "\(exerciseCount(for: index)) EXERCISES · PREVIEW",
                    highlighted: false
                )
            }
            .buttonStyle(.plain)
        }
    }
}
