import Foundation

/// What to offer when the week's workouts no longer fit, and which choice to recommend (D-77). Pure.
enum ScheduleAdvice {
    enum Choice: Equatable, Sendable { case push, dropLast, skip }

    struct Advice: Equatable, Sendable {
        let recommended: Choice
        let reason: String
    }

    /// "Upper A" and "Upper B" train the same areas; "Push" and "Pull" don't.
    static func family(_ label: String) -> String {
        label.lowercased().split(separator: " ").first.map(String.init) ?? label.lowercased()
    }

    static func isLegs(_ label: String) -> Bool { ["lower", "legs", "leg"].contains(family(label)) }

    /// Dropping is fine when what's dropped was already trained this week; otherwise keep it and push.
    static func advise(done: [String], remaining: [String], shortBy: Int) -> Advice {
        let dropped = remaining.suffix(shortBy)
        let kept = done + remaining.dropLast(shortBy)
        guard shortBy == 1, let last = dropped.last else {
            return Advice(recommended: .push, reason: "\(shortBy) workouts don't fit. Pushing keeps them all.")
        }
        let times = kept.filter { family($0) == family(last) }.count
        guard times >= 1 else {
            return Advice(recommended: .push, reason: "\(last) is the only one of its kind this week, so it's worth keeping.")
        }
        return Advice(recommended: .dropLast,
                      reason: "You'll still train \(family(last)) \(times == 1 ? "once" : "\(times)×") this week without \(last).")
    }

    /// Warns when an order puts two leg sessions back to back.
    static func warning(order: [String]) -> String? {
        zip(order, order.dropFirst()).contains { isLegs($0) && isLegs($1) } ? "Puts two leg days back to back." : nil
    }
}

extension TrainingWeek {
    /// The next day a workout is planned, after today (or the start of the next week once this one is done).
    func nextTrainingDay(now: Date, calendar: Calendar) -> Date {
        let tomorrow = Self.add(1, to: calendar.startOfDay(for: now), calendar)
        var day = isComplete ? max(end, tomorrow) : tomorrow
        for _ in 0..<7 {
            if trainingDays.contains(Self.weekday(day, calendar)) { return day }
            if !isComplete, day < end {
                let later = (1..<8).map { Self.add($0, to: day, calendar) }
                    .filter { $0 < end && trainingDays.contains(Self.weekday($0, calendar)) }.count
                if left > later { return day }
            }
            day = Self.add(1, to: day, calendar)
        }
        return tomorrow
    }

    /// The next `limit` sessions after the current one, stepping over skipped ones.
    func upcoming(after counter: Int, limit: Int) -> [Int] {
        var out: [Int] = []
        var c = counter
        while out.count < limit { c = next(after: c); out.append(c) }
        return out
    }
}
