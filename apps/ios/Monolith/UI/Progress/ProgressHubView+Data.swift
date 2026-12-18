import Foundation

extension ProgressHubView {
    var records: [HistoryMetrics.SessionRecord] { logs.map { HistoryMetrics.SessionRecord(log: $0) } }

    var milestones: [Milestones.Milestone] {
        let cal = NutritionDays.calendar(profile.timeZone)
        var protein: [Date: Double] = [:]
        for e in foodEntries { protein[cal.startOfDay(for: e.loggedAt), default: 0] += e.proteinG }
        return Milestones.all(
            workoutDates: logs.map(\.startedAt), records: records, lookup: StrengthProgress.catalogLookup,
            weekStreak: TodayRings.weekStreak(sessionDates: logs.map(\.startedAt), daysPerWeek: profile.daysPerWeek),
            proteinStreakDays: Milestones.proteinStreak(dailyProtein: protein, target: profile.proteinTargetG,
                                                        today: .now, calendar: cal))
    }
}
