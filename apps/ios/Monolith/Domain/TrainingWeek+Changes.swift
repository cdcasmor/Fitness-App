import Foundation

/// Everything that can change a training week (D-77): time passing, finishing, resting, and the choices
/// offered when the remaining workouts no longer fit.
extension TrainingWeek {
    struct Logged: Sendable { let startedAt: Date; let sessionIndex: Int }

    /// First run on an existing install: put this calendar week's program workouts into the current week.
    static func initial(owner: Double, completed: Int, perWeek: Int, logs: [Logged], now: Date, calendar: Calendar) -> TrainingWeek {
        let perWeek = max(1, perWeek)
        let monday = monday(of: now, calendar)
        let recent = logs.filter { $0.startedAt >= monday && $0.startedAt <= now }.sorted { $0.startedAt < $1.startedAt }
        let done = Array(recent.map(\.sessionIndex).suffix(perWeek))
        // Someone brand new starts today; everyone else is on Monday–Sunday.
        let start = completed == 0 && done.isEmpty ? calendar.startOfDay(for: now) : monday
        // The last workout of a full week belongs to the week it finished, not the one after.
        let finishedWeek = done.count == perWeek && completed > 0 && completed % perWeek == 0
        return TrainingWeek(
            owner: owner, week: Mesocycle.week(completedSessions: finishedWeek ? completed - 1 : completed, daysPerWeek: perWeek),
            start: start, end: add(7, to: start, calendar), perWeek: perWeek, done: done,
            firstCounter: max(0, completed - done.count), trainingDays: defaultDays(perWeek),
            lastTrained: logs.filter { $0.startedAt <= now }.map(\.startedAt).max())
    }

    /// A program that starts now (new, regenerated or imported). A workout already done today counts.
    static func fresh(owner: Double, perWeek: Int, completed: Int, trainedToday: Bool, now: Date, calendar: Calendar) -> TrainingWeek {
        let start = calendar.startOfDay(for: now)
        return TrainingWeek(
            owner: owner, week: 1, start: start, end: add(7, to: start, calendar), perWeek: max(1, perWeek),
            done: trainedToday ? [0] : [], firstCounter: max(0, completed - (trainedToday ? 1 : 0)),
            trainingDays: defaultDays(perWeek), lastTrained: trainedToday ? now : nil)
    }

    /// Moves on to the next week once this one is complete and over. Unfinished weeks wait for a choice.
    mutating func refresh(perWeek newPerWeek: Int, counter: Int, now: Date, calendar: Calendar) {
        let wanted = max(1, newPerWeek)
        if wanted != perWeek {
            perWeek = wanted
            trainingDays = Self.defaultDays(wanted)
        }
        skippedAhead.removeAll { $0 < counter }
        if isComplete, calendar.startOfDay(for: now) >= end { roll(startingAt: end, counter: counter, calendar: calendar) }
    }

    mutating func roll(startingAt day: Date, counter: Int, calendar: Calendar) {
        previous = Finished(week: week, start: start, end: min(end, day), done: done.count, dropped: dropped)
        week = Self.following(week)
        start = calendar.startOfDay(for: day)
        end = Self.add(7, to: start, calendar)
        done = []
        dropped = 0
        firstCounter = counter
    }

    /// Records a finished program workout and returns the counter of the next one. A session done out of
    /// order is stepped over later instead of being offered twice.
    mutating func finish(sessionIndex: Int, counter: Int, count: Int, now: Date, calendar: Calendar) -> Int {
        if isComplete { roll(startingAt: now, counter: counter, calendar: calendar) }
        let count = max(1, count)
        let upcoming = remaining(from: counter)
        done.append(sessionIndex)
        lastTrained = now
        restedOn = nil
        easeSessions = max(0, easeSessions - 1)
        if counter % count != sessionIndex, let early = upcoming.first(where: { $0 % count == sessionIndex }) {
            skippedAhead.append(early)
            return counter
        }
        return next(after: counter)
    }

    mutating func rest(now: Date) { restedOn = now }
    mutating func undoRest() { restedOn = nil }

    /// Push: every workout stays, the week ends later.
    mutating func push(now: Date, calendar: Calendar) {
        end = max(end, Self.add(left, to: firstFreeDay(now: now, calendar: calendar), calendar))
    }

    /// Drop the last: the week ends on time without its final session(s). When the split fills the week
    /// exactly (Push/Pull/Legs on 3 days) the dropped session is gone and next week starts at the top; when
    /// it rotates across weeks (4 sessions over 6 days) the rotation just carries on, so nothing is neglected.
    mutating func dropLast(counter: Int, count: Int, now: Date, calendar: Calendar) {
        let short = shortBy(now: now, calendar: calendar)
        guard short > 0 else { return }
        if perWeek % max(1, count) == 0 { skippedAhead += remaining(from: counter).suffix(short) }
        dropped += short
    }

    /// Skip one chosen session. Returns the counter of the next workout.
    mutating func skip(_ target: Int, counter: Int) -> Int {
        guard !isComplete else { return next(after: counter) }
        dropped += 1
        if target == counter { return next(after: counter) }
        skippedAhead.append(target)
        return counter
    }

    /// Start this week again from today. Returns the counter to go back to.
    mutating func repeatWeek(easy: Bool, now: Date, calendar: Calendar) -> Int {
        start = calendar.startOfDay(for: now)
        end = Self.add(7, to: start, calendar)
        done = []
        dropped = 0
        skippedAhead = []
        restedOn = nil
        easeSessions = easy ? 2 : 0
        return firstCounter
    }

    /// Changes the training days; ignored unless there is one per session.
    mutating func setTrainingDays(_ days: Set<Int>) {
        guard days.count == min(7, perWeek), days.allSatisfy({ (0..<7).contains($0) }) else { return }
        trainingDays = days.sorted()
    }
}
