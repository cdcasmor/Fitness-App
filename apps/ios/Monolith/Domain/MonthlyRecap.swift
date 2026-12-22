import Foundation

/// Monthly recap (approved 18 Dec): a month in numbers, shareable. Pure.
enum MonthlyRecap {
    struct Recap: Equatable, Sendable {
        let month: Date
        let workouts: Int
        let sets: Int
        let volumeKg: Double
        let prs: Int
        let weightChangeKg: Double?
        let proteinDays: Int
        let bestWeekWorkouts: Int
        /// Sets at RPE 7+ (WeeklyLiftProgress) and total session time; replace tonnage on the card (owner, 22 Dec).
        var hardSets = 0
        var minutesTrained = 0

        var timeText: String {
            minutesTrained < 60 ? "\(minutesTrained) min" : String(format: "%.1f h", Double(minutesTrained) / 60)
        }

        /// The card's one row of four: Workouts · Hard sets · PRs · Time.
        var headline: [(String, String)] {
            [("Workouts", "\(workouts)"), ("Hard sets", "\(hardSets)"), ("PRs", "\(prs)"), ("Time", timeText)]
        }

        var title: String { month.formatted(.dateTime.month(.wide)) }

        /// Stats for the share card, skipping the ones with nothing to say.
        var stats: [(String, String)] {
            var out = headline
            if let w = weightChangeKg { out.append(("Weight", String(format: "%+.1f kg", w))) }
            if proteinDays > 0 { out.append(("Protein days", "\(proteinDays)")) }
            return out
        }
    }

    /// The month containing `date`. `prDates`: dates of PRs; `weights`: weigh-ins; `proteinHitDays`: days at target.
    static func recap(for date: Date, records: [HistoryMetrics.SessionRecord], prDates: [Date], weights: [(Date, Double)],
                      proteinHitDays: [Date], calendar: Calendar) -> Recap? {
        guard let month = calendar.dateInterval(of: .month, for: date) else { return nil }
        let inMonth = records.filter { month.contains($0.startedAt) }
        guard !inMonth.isEmpty else { return nil }
        let sets = inMonth.flatMap(\.sets)
        let w = weights.filter { month.contains($0.0) }.sorted { $0.0 < $1.0 }
        let byWeek = Dictionary(grouping: inMonth) { calendar.component(.weekOfYear, from: $0.startedAt) }
        return Recap(
            month: month.start, workouts: inMonth.count, sets: sets.count,
            volumeKg: HistoryMetrics.totalVolumeKg(sets: sets),
            prs: prDates.filter { month.contains($0) }.count,
            weightChangeKg: w.count >= 2 ? ((w.last!.1 - w.first!.1) * 10).rounded() / 10 : nil,
            proteinDays: Set(proteinHitDays.filter { month.contains($0) }.map { calendar.startOfDay(for: $0) }).count,
            bestWeekWorkouts: byWeek.values.map(\.count).max() ?? 0,
            hardSets: WeeklyLiftProgress.hardSets(sets),
            minutesTrained: inMonth.reduce(0) { $0 + max(0, Int($1.endedAt.timeIntervalSince($1.startedAt) / 60)) })
    }

    /// Show last month's recap in the first 7 days of a month, otherwise this month so far.
    static func monthToShow(now: Date, calendar: Calendar) -> Date {
        calendar.component(.day, from: now) <= 7 ? (calendar.date(byAdding: .month, value: -1, to: now) ?? now) : now
    }
}
