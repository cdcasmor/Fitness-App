import Foundation

/// The weekly review on the lifter's real program week (D-77), not on "any 7 days".
extension WeeklyInsightsMetrics {
    struct Window: Equatable, Sendable {
        let start: Date
        let sessionsDone: Int
        let dropped: Int
        let days: Int
        let inProgress: Bool
    }

    /// The week to review: the current one, or last week until this one has its first workout.
    static func review(of week: TrainingWeek, now: Date, calendar: Calendar) -> (week: Int, window: Window, now: Date) {
        func dayCount(_ from: Date, _ to: Date) -> Int {
            min(7, max(1, calendar.dateComponents([.day], from: from, to: to).day ?? 7))
        }
        if week.done.isEmpty, let last = week.previous, last.done > 0 {
            let end = last.end.addingTimeInterval(-1)
            return (last.week, Window(start: last.start, sessionsDone: last.done, dropped: last.dropped,
                                      days: dayCount(last.start, last.end), inProgress: false), min(end, now))
        }
        let tomorrow = TrainingWeek.add(1, to: calendar.startOfDay(for: now), calendar)
        return (week.week, Window(start: week.start, sessionsDone: week.done.count, dropped: week.dropped,
                                  days: dayCount(week.start, tomorrow), inProgress: !week.isComplete), now)
    }

    @MainActor
    static func compute(schedule: TrainingWeek, profile: Profile, logs: [WorkoutLog], foodEntries: [FoodEntry], now: Date) -> Snapshot {
        let review = review(of: schedule, now: now, calendar: NutritionDays.calendar(profile.timeZone))
        return compute(
            weekLabel: "Week \(review.week) of 6", daysPerWeek: schedule.perWeek,
            kcalTarget: profile.kcalTarget, proteinTargetG: profile.proteinTargetG, timeZone: profile.timeZone,
            sessions: logs.map(HistoryMetrics.SessionRecord.init(log:)),
            foods: foodEntries.map { .init(loggedAt: $0.loggedAt, kcal: $0.kcal, proteinG: $0.proteinG) },
            now: review.now, window: review.window)
    }
}
