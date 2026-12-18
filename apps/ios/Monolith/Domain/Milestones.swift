import Foundation

/// Milestones and badges (approved 18 Dec): workout counts, first heavy lifts, streaks, protein days.
/// Each has the date it was reached (nil = not yet) so Progress can show recent ones and the next goal. Pure.
enum Milestones {
    struct Milestone: Identifiable, Equatable, Sendable {
        let id: String
        let title: String
        let detail: String
        let symbol: String
        let achievedAt: Date?
        /// For one not reached yet: how far along, 0...1.
        let progress: Double
        /// Streak-type milestones hold while the streak lasts; their date is "now", so they list after dated ones.
        var ongoing = false
    }

    static let workoutCounts = [1, 10, 25, 50, 100, 250]
    static let liftLoads: [Double] = [60, 100, 140, 180]
    static let streakWeeks = [4, 8, 12, 26]

    static func all(workoutDates: [Date], records: [HistoryMetrics.SessionRecord], lookup: StrengthProgress.Lookup,
                    weekStreak: Int, proteinStreakDays: Int, now: Date = .now) -> [Milestone] {
        let dates = workoutDates.sorted()
        var out: [Milestone] = workoutCounts.map { n in
            Milestone(id: "workouts-\(n)", title: n == 1 ? "First workout" : "\(n) workouts",
                      detail: n == 1 ? "The hardest one" : "\(n) sessions logged", symbol: "figure.strengthtraining.traditional",
                      achievedAt: dates.count >= n ? dates[n - 1] : nil, progress: min(1, Double(dates.count) / Double(n)))
        }
        out += firstHeavyLifts(records: records, lookup: lookup)
        out += streakWeeks.map { w in
            Milestone(id: "streak-\(w)", title: "\(w)-week streak", detail: "Every planned session, \(w) weeks running",
                      symbol: "flame", achievedAt: weekStreak >= w ? now : nil, progress: min(1, Double(weekStreak) / Double(w)),
                      ongoing: true)
        }
        out.append(Milestone(id: "protein-7", title: "Protein week", detail: "Protein target 7 days in a row",
                             symbol: "fork.knife", achievedAt: proteinStreakDays >= 7 ? now : nil,
                             progress: min(1, Double(proteinStreakDays) / 7), ongoing: true))
        return out
    }

    /// "First 100 kg bench press": the first session your best set on a main lift reached each load.
    static func firstHeavyLifts(records: [HistoryMetrics.SessionRecord], lookup: StrengthProgress.Lookup) -> [Milestone] {
        let lifts = StrengthProgress.lifts(records: records, lookup: lookup)
        return lifts.flatMap { lift -> [Milestone] in
            let best = lift.history.bestLoadKg
            return liftLoads.compactMap { load in
                let first = lift.history.points.first { $0.bestLoadKg >= load }
                guard first != nil || best >= load * 0.75 else { return nil } // only show near or reached
                return Milestone(id: "lift-\(lift.exerciseId)-\(Int(load))", title: "First \(Int(load)) kg \(lift.name)",
                                 detail: "Best set at or above \(Int(load)) kg", symbol: "scalemass",
                                 achievedAt: first?.date, progress: min(1, best / load))
            }
        }
    }

    /// Reached ones newest first, and the closest one not reached yet.
    static func recentAndNext(_ all: [Milestone], recent: Int = 3) -> (recent: [Milestone], next: Milestone?) {
        let reached = all.filter { $0.achievedAt != nil }.sorted { a, b in
            a.ongoing != b.ongoing ? !a.ongoing : a.achievedAt! > b.achievedAt!
        }
        let next = all.filter { $0.achievedAt == nil }.max { $0.progress < $1.progress }
        return (Array(reached.prefix(recent)), next)
    }

    /// Consecutive days, ending yesterday or today, at ≥ 90 % of the protein target.
    static func proteinStreak(dailyProtein: [Date: Double], target: Int, today: Date, calendar: Calendar) -> Int {
        guard target > 0 else { return 0 }
        let goal = Double(target) * 0.9
        var day = calendar.startOfDay(for: today)
        if (dailyProtein[day] ?? 0) < goal { day = calendar.date(byAdding: .day, value: -1, to: day) ?? day }
        var n = 0
        while (dailyProtein[day] ?? 0) >= goal, n < 3650 {
            n += 1
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return n
    }
}
