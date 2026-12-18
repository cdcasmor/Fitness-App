import Foundation

/// Today rings (approved 18 Dec): Train · Protein · Steps · Sleep, and the weekly training streak. Pure.
enum TodayRings {
    enum Kind: String, CaseIterable, Sendable { case train = "Train", protein = "Protein", steps = "Steps", sleep = "Sleep" }

    struct Ring: Equatable, Identifiable, Sendable {
        let kind: Kind
        /// 0...1, or nil when there's no data yet (the ring shows "no data", never a fake zero).
        let progress: Double?
        let detail: String
        var id: Kind { kind }
        var closed: Bool { (progress ?? 0) >= 1 }
    }

    static let sleepGoalMinutes = 7.0 * 60
    static let proteinCloseShare = 0.9

    /// Train closes with a session today, or on a rest day once this week's sessions are done.
    static func rings(trainedToday: Bool, sessionsThisWeek: Int, daysPerWeek: Int,
                      proteinG: Double, proteinTargetG: Int, steps: Int?, stepsGoal: Int, sleepMinutes: Double?) -> [Ring] {
        let weekDone = sessionsThisWeek >= max(1, daysPerWeek)
        let train = Ring(kind: .train, progress: trainedToday || weekDone ? 1 : 0,
                         detail: trainedToday ? "Done" : weekDone ? "Rest day" : "\(sessionsThisWeek)/\(daysPerWeek) this week")
        let protein = Ring(kind: .protein,
                           progress: proteinTargetG > 0 ? min(1, proteinG / (Double(proteinTargetG) * proteinCloseShare)) : nil,
                           detail: proteinTargetG > 0 ? "\(Int(proteinG))/\(proteinTargetG) g" : "No target")
        let goal = max(1000, stepsGoal)
        let stepsRing = Ring(kind: .steps, progress: steps.map { min(1, Double($0) / Double(goal)) },
                             detail: steps.map { "\($0.formatted())" } ?? "No data")
        let sleep = Ring(kind: .sleep, progress: sleepMinutes.map { min(1, $0 / sleepGoalMinutes) },
                         detail: sleepMinutes.map { String(format: "%.1f h", $0 / 60) } ?? "No data")
        return [train, protein, stepsRing, sleep]
    }

    /// Consecutive ISO weeks, counting back from last week, that hit the weekly session target; this week
    /// adds one once it's hit too (so an unfinished week never breaks the streak).
    static func weekStreak(sessionDates: [Date], daysPerWeek: Int, now: Date = .now,
                           calendar: Calendar = Calendar(identifier: .iso8601)) -> Int {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = calendar.timeZone
        func count(weeksAgo: Int) -> Int {
            guard let day = cal.date(byAdding: .weekOfYear, value: -weeksAgo, to: now),
                  let week = cal.dateInterval(of: .weekOfYear, for: day) else { return 0 }
            return sessionDates.filter { week.contains($0) }.count
        }
        let target = max(1, daysPerWeek)
        var streak = count(weeksAgo: 0) >= target ? 1 : 0
        var back = 1
        while back <= 520, count(weeksAgo: back) >= target { streak += 1; back += 1 }
        return streak
    }
}
