import Foundation

/// The program week the lifter is in, on real days (D-77, owner 22 Dec). Before this, "week" meant three
/// things: any 7 days (weekly brief), position in the block, and Monday–Sunday (day circles).
/// `Profile.completedSessions` still says which session is next; this says which week it is, what is done in
/// it, and how many days are left. Pure: every rule takes `now` and a calendar.
struct TrainingWeek: Codable, Equatable, Sendable {
    /// A finished (or repeated) week, kept so the weekly review has something to show on Monday morning.
    struct Finished: Codable, Equatable, Sendable {
        let week: Int
        let start: Date
        let end: Date
        let done: Int
        let dropped: Int
    }

    enum Day: Equatable, Sendable { case train, plannedRest, restedToday, doneToday, weekComplete }

    static let blockWeeks = 6

    /// Which profile this belongs to, so another account or a fresh install never reads it.
    var owner: Double
    /// 1...6 in the block.
    var week: Int
    /// First day of the week (midnight) and the first day after it. Pushing workouts moves `end`.
    var start: Date
    var end: Date
    var perWeek: Int
    /// Session indices finished this week, in order.
    var done: [Int] = []
    /// Sessions the lifter chose to drop or skip this week.
    var dropped = 0
    /// Rotation counters later in the program that won't be offered (skipped, or already done early).
    var skippedAhead: [Int] = []
    /// `completedSessions` when the week began, so "Repeat this week" can go back to it.
    var firstCounter: Int
    /// Monday = 0 … Sunday = 6.
    var trainingDays: [Int]
    var restedOn: Date?
    var lastTrained: Date?
    /// Lighter sessions left after a long break ("Ease back in").
    var easeSessions = 0
    var previous: Finished?

    // MARK: Reading the week

    var left: Int { max(0, perWeek - done.count - dropped) }
    var isComplete: Bool { left == 0 }
    /// The week the next workout belongs to: once this week is complete, training again starts the next one.
    var weekForNextSession: Int { isComplete ? Self.following(week) : week }

    static func following(_ week: Int) -> Int { week % blockWeeks + 1 }

    /// "2 of 6", or "5 of 6 · 1 dropped".
    var countText: String { "\(done.count) of \(perWeek)" + (dropped > 0 ? " · \(dropped) dropped" : "") }

    func usedToday(now: Date, calendar: Calendar) -> Bool {
        [restedOn, lastTrained].contains { $0.map { calendar.isDate($0, inSameDayAs: now) } ?? false }
    }

    /// The first day a workout can still happen: today, or tomorrow once today is used.
    func firstFreeDay(now: Date, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now)
        return usedToday(now: now, calendar: calendar) ? Self.add(1, to: today, calendar) : today
    }

    func daysLeft(now: Date, calendar: Calendar) -> Int {
        max(0, calendar.dateComponents([.day], from: firstFreeDay(now: now, calendar: calendar), to: end).day ?? 0)
    }

    /// Workouts that no longer fit in the days left. Above zero, the lifter has to choose.
    func shortBy(now: Date, calendar: Calendar) -> Int { max(0, left - daysLeft(now: now, calendar: calendar)) }

    /// A week or more without training: pushing or dropping makes no sense, so offer a restart instead.
    func isComeback(now: Date, calendar: Calendar) -> Bool {
        guard shortBy(now: now, calendar: calendar) > 0 else { return false }
        let from = calendar.startOfDay(for: lastTrained ?? start)
        return (calendar.dateComponents([.day], from: from, to: calendar.startOfDay(for: now)).day ?? 0) >= 7
    }

    func day(now: Date, calendar: Calendar) -> Day {
        if let restedOn, calendar.isDate(restedOn, inSameDayAs: now) { return .restedToday }
        if let lastTrained, calendar.isDate(lastTrained, inSameDayAs: now) { return .doneToday }
        if isComplete { return .weekComplete }
        let today = calendar.startOfDay(for: now)
        guard !trainingDays.contains(Self.weekday(today, calendar)) else { return .train }
        // A day off stays off only while the remaining training days can hold the remaining workouts,
        // so a rest taken on Thursday turns Sunday into a training day.
        var later = 0
        var day = Self.add(1, to: today, calendar)
        while day < end {
            if trainingDays.contains(Self.weekday(day, calendar)) { later += 1 }
            day = Self.add(1, to: day, calendar)
        }
        return left <= later ? .plannedRest : .train
    }

    /// The rest of this week's workouts as rotation counters, starting at the next one.
    func remaining(from counter: Int) -> [Int] {
        var out: [Int] = []
        var c = counter
        while out.count < left {
            if !skippedAhead.contains(c) { out.append(c) }
            c += 1
        }
        return out
    }

    /// The counter after `counter`, stepping over sessions that were skipped or done early.
    func next(after counter: Int) -> Int {
        var c = counter + 1
        while skippedAhead.contains(c) { c += 1 }
        return c
    }

    // MARK: Dates

    /// Monday = 0 … Sunday = 6.
    static func weekday(_ date: Date, _ calendar: Calendar) -> Int { (calendar.component(.weekday, from: date) + 5) % 7 }

    static func add(_ days: Int, to date: Date, _ calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date.addingTimeInterval(Double(days) * 86_400)
    }

    static func monday(of now: Date, _ calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: now)
        return add(-weekday(today, calendar), to: today, calendar)
    }

    /// Default training days (Sunday off on 6 days), the same ones the reminders already used.
    static func defaultDays(_ perWeek: Int) -> [Int] {
        if perWeek >= 7 { return Array(0..<7) }
        if perWeek <= 1 { return [0] }
        return WorkoutReminders.weekdays(forDaysPerWeek: perWeek).map { ($0 + 5) % 7 }.sorted()
    }
}
