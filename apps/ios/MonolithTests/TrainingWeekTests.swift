import Foundation
import Testing
@testable import Monolith

/// D-77: one real week, rest days, and what happens when the workouts no longer fit. Dates: Mon 7 Dec 2026 on.
@Suite("Training week")
struct TrainingWeekTests {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/London")!
        return c
    }()

    /// 7 Dec 2026 is a Monday.
    private func day(_ d: Int, _ hour: Int = 18) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }

    /// Six days a week, four rotating sessions, a new week starting Monday the 7th.
    private func week(perWeek: Int = 6) -> TrainingWeek {
        TrainingWeek(owner: 1, week: 1, start: cal.startOfDay(for: day(7)), end: cal.startOfDay(for: day(14)),
                     perWeek: perWeek, firstCounter: 0, trainingDays: TrainingWeek.defaultDays(perWeek))
    }

    private func train(_ w: inout TrainingWeek, _ counter: inout Int, on d: Int, count: Int = 4) {
        counter = w.finish(sessionIndex: counter % count, counter: counter, count: count, now: day(d), calendar: cal)
    }

    @Test func mondayIsMonday() {
        #expect(TrainingWeek.weekday(day(7), cal) == 0)
        #expect(TrainingWeek.defaultDays(6) == [0, 1, 2, 3, 4, 5])
        #expect(TrainingWeek.defaultDays(4) == [0, 1, 3, 4])
    }

    @Test func existingLifterInWeekTwoSeesTwoOfSix() {
        // Six sessions done in total, two of them this week (Mon, Tue): week 2, 2 of 6, not 6 of 6.
        let logs = [(2, 0), (3, 1), (4, 2), (5, 3), (7, 0), (8, 1)].map { TrainingWeek.Logged(startedAt: day($0.0), sessionIndex: $0.1) }
        let w = TrainingWeek.initial(owner: 1, completed: 6, perWeek: 6, logs: logs, now: day(8, 22), calendar: cal)
        #expect(w.week == 2)
        #expect(w.countText == "2 of 6")
        #expect(w.start == cal.startOfDay(for: day(7)))
        #expect(w.remaining(from: 6).map { $0 % 4 } == [2, 3, 0, 1]) // Upper B is still next
        #expect(w.day(now: day(8, 22), calendar: cal) == .doneToday)
        #expect(w.shortBy(now: day(8, 22), calendar: cal) == 0)
    }

    @Test func finishingTheWeekTodayStaysInThatWeek() {
        let logs = [7, 8, 9, 10].enumerated().map { TrainingWeek.Logged(startedAt: day($0.element), sessionIndex: $0.offset) }
        let w = TrainingWeek.initial(owner: 1, completed: 4, perWeek: 4, logs: logs, now: day(10, 22), calendar: cal)
        #expect(w.week == 1)
        #expect(w.isComplete)
        #expect(w.weekForNextSession == 2)
    }

    @Test func brandNewLifterStartsToday() {
        let w = TrainingWeek.initial(owner: 1, completed: 0, perWeek: 4, logs: [], now: day(11), calendar: cal)
        #expect(w.start == cal.startOfDay(for: day(11)))
        #expect(w.shortBy(now: day(11), calendar: cal) == 0)
    }

    @Test func fullWeekThenSundayOffThenNextWeek() {
        var w = week(), c = 0
        for d in 7...12 { #expect(w.day(now: day(d, 9), calendar: cal) == .train); train(&w, &c, on: d) }
        #expect(w.countText == "6 of 6")
        #expect(w.day(now: day(13), calendar: cal) == .weekComplete)
        w.refresh(perWeek: 6, counter: c, now: day(13), calendar: cal)
        #expect(w.week == 1) // still this week on Sunday
        w.refresh(perWeek: 6, counter: c, now: day(14, 7), calendar: cal)
        #expect(w.week == 2)
        #expect(w.countText == "0 of 6")
        #expect(w.previous?.done == 6)
        #expect(c == 6)
    }

    @Test func firstRestUsesTheSpareDaySecondNeedsAChoice() {
        var w = week(), c = 0
        train(&w, &c, on: 7)
        w.rest(now: day(8))
        #expect(w.day(now: day(8), calendar: cal) == .restedToday)
        #expect(w.shortBy(now: day(8), calendar: cal) == 0)
        for d in 9...12 { train(&w, &c, on: d) }
        #expect(w.day(now: day(13, 9), calendar: cal) == .train) // Sunday is needed now
        #expect(w.done.count == 5)

        var second = week(), k = 0
        train(&second, &k, on: 7)
        second.rest(now: day(8))
        second.rest(now: day(9))
        #expect(second.shortBy(now: day(9), calendar: cal) == 1)
        second.undoRest()
        #expect(second.shortBy(now: day(9), calendar: cal) == 0)
    }

    @Test func restNeverCountsAsDone() {
        var w = week()
        w.rest(now: day(7))
        #expect(w.done.isEmpty)
        #expect(w.left == 6)
    }

    @Test func missingDaysWithoutOpeningTheAppIsTheSameAsResting() {
        var w = week(), c = 0
        train(&w, &c, on: 7)
        #expect(w.shortBy(now: day(9, 8), calendar: cal) == 0) // 5 left, Wed–Sun
        #expect(w.shortBy(now: day(10, 8), calendar: cal) == 1)
    }

    @Test func pushKeepsEveryWorkoutAndEndsTheWeekLater() {
        var w = week(), c = 0
        train(&w, &c, on: 7)
        w.push(now: day(10, 8), calendar: cal)
        #expect(w.left == 5)
        #expect(w.shortBy(now: day(10, 8), calendar: cal) == 0)
        #expect(w.end == cal.startOfDay(for: day(15))) // Mon 14 is the last day
        for d in 10...14 { train(&w, &c, on: d) }
        w.refresh(perWeek: 6, counter: c, now: day(15, 8), calendar: cal)
        #expect(w.week == 2)
        #expect(w.start == cal.startOfDay(for: day(15)))
    }

    @Test func droppingTheLastEndsOnTimeAndKeepsARotatingSplitInOrder() {
        var w = week(), c = 0
        train(&w, &c, on: 7)
        w.dropLast(counter: c, count: 4, now: day(10, 8), calendar: cal)
        #expect(w.countText == "1 of 6 · 1 dropped")
        #expect(w.remaining(from: c) == [1, 2, 3, 4])
        for d in 10...13 { train(&w, &c, on: d) }
        #expect(w.isComplete)
        #expect(c == 5) // the rotation carries on with the session that was dropped
    }

    @Test func droppingTheLastInAFixedSplitStartsNextWeekAtTheTop() {
        var w = week(perWeek: 3), c = 0
        train(&w, &c, on: 7, count: 3)
        w.dropLast(counter: c, count: 3, now: day(13, 8), calendar: cal) // two left, one day
        train(&w, &c, on: 13, count: 3)
        #expect(w.isComplete)
        #expect(c == 3) // Push, not Legs
    }

    @Test func skippingOneKeepsTheOthersInOrder() {
        var w = week(), c = 0
        train(&w, &c, on: 7)
        c = w.skip(c, counter: c)
        #expect(c == 2)
        #expect(w.countText == "1 of 6 · 1 dropped")
        c = w.skip(4, counter: c)
        #expect(w.remaining(from: c) == [2, 3, 5])
        #expect(w.next(after: 3) == 5)
    }

    @Test func aSessionDoneEarlyIsNotOfferedTwice() {
        var w = week(), c = 0
        c = w.finish(sessionIndex: 1, counter: c, count: 4, now: day(7), calendar: cal)
        #expect(c == 0)
        #expect(w.remaining(from: c) == [0, 2, 3, 4, 5])
        train(&w, &c, on: 8)
        #expect(c == 2)
    }

    @Test func trainingAfterACompleteWeekStartsTheNextOne() {
        var w = week(perWeek: 4), c = 0
        for d in [7, 8, 10, 11] { train(&w, &c, on: d) }
        #expect(w.weekForNextSession == 2)
        train(&w, &c, on: 13)
        #expect(w.week == 2)
        #expect(w.countText == "1 of 4")
    }

    @Test func aWeekAwayOffersARestart() {
        var w = week(), c = 0
        train(&w, &c, on: 7)
        #expect(!w.isComeback(now: day(12), calendar: cal))
        #expect(w.isComeback(now: day(16), calendar: cal))
        c = w.repeatWeek(easy: true, now: day(16), calendar: cal)
        #expect(c == 0)
        #expect(w.easeSessions == 2)
        #expect(w.shortBy(now: day(16), calendar: cal) == 0)
        train(&w, &c, on: 16)
        #expect(w.easeSessions == 1)
    }

    @Test func weekSixRollsIntoANewBlock() {
        var w = week(perWeek: 1), c = 5
        w.week = 6
        train(&w, &c, on: 7)
        w.refresh(perWeek: 1, counter: c, now: day(14), calendar: cal)
        #expect(w.week == 1)
    }

    @Test func trainingDaysNeedOnePerSession() {
        var w = week()
        w.setTrainingDays([1, 2, 3])
        #expect(w.trainingDays == [0, 1, 2, 3, 4, 5])
        w.setTrainingDays([1, 2, 3, 4, 5, 6])
        #expect(w.day(now: day(7), calendar: cal) == .plannedRest) // Monday off now
    }

    @Test func nextTrainingDaySkipsRestDays() {
        var w = week(perWeek: 4), c = 0
        train(&w, &c, on: 7); train(&w, &c, on: 8)
        #expect(cal.isDate(w.nextTrainingDay(now: day(8), calendar: cal), inSameDayAs: day(10)))
        train(&w, &c, on: 10); train(&w, &c, on: 11)
        #expect(cal.isDate(w.nextTrainingDay(now: day(11), calendar: cal), inSameDayAs: day(14)))
    }

    @Test func savedWeekRoundTrips() throws {
        var w = week()
        w.rest(now: day(7))
        #expect(try JSONDecoder().decode(TrainingWeek.self, from: JSONEncoder().encode(w)) == w)
    }

    @Test func adviceDropsOnlyWhatIsAlreadyTrained() {
        #expect(ScheduleAdvice.advise(done: ["Upper A"], remaining: ["Lower A", "Upper B"], shortBy: 1).recommended == .dropLast)
        #expect(ScheduleAdvice.advise(done: ["Push"], remaining: ["Pull", "Legs"], shortBy: 1).recommended == .push)
        #expect(ScheduleAdvice.advise(done: [], remaining: ["Upper A", "Lower A", "Upper B"], shortBy: 2).recommended == .push)
        #expect(ScheduleAdvice.warning(order: ["Lower A", "Lower B"]) != nil)
        #expect(ScheduleAdvice.warning(order: ["Lower A", "Upper B", "Lower B"]) == nil)
    }

    @Test func weeklyReviewUsesTheRealWeek() {
        var w = week(), c = 0
        train(&w, &c, on: 7); train(&w, &c, on: 8)
        let running = WeeklyInsightsMetrics.review(of: w, now: day(8, 22), calendar: cal)
        #expect(running.window.sessionsDone == 2)
        #expect(running.window.days == 2)
        #expect(running.window.inProgress)
        for d in 9...12 { train(&w, &c, on: d) }
        w.refresh(perWeek: 6, counter: c, now: day(14, 7), calendar: cal)
        let monday = WeeklyInsightsMetrics.review(of: w, now: day(14, 7), calendar: cal)
        #expect(monday.week == 1) // last week's review until this week has a workout
        #expect(monday.window.sessionsDone == 6)
        #expect(monday.window.days == 7)
        #expect(!monday.window.inProgress)
    }

    @Test func aRunningWeekComparesWithTheSamePointLastWeek() {
        func session(_ d: Int) -> HistoryMetrics.SessionRecord {
            .init(label: "Upper A", startedAt: day(d), endedAt: day(d, 19),
                  sets: [LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 8, rpe: 8)])
        }
        let snap = WeeklyInsightsMetrics.compute(
            weekLabel: "Week 2 of 6", daysPerWeek: 6, kcalTarget: 2500, proteinTargetG: 180, timeZone: cal.timeZone,
            sessions: [7, 8, 9, 10, 14, 15].map(session), foods: [], now: day(15, 22),
            window: .init(start: cal.startOfDay(for: day(14)), sessionsDone: 2, dropped: 0, days: 2, inProgress: true))
        #expect(snap.sessionsCompleted == 2)
        #expect(snap.hardSets == 2)
        #expect(snap.priorHardSets == 2) // Mon + Tue last week, not all four
        #expect(snap.fallbackNarrative.headline == "2 of 6 sessions so far")
        #expect(snap.fallbackNarrative.focusNextWeek == "4 sessions left this week.")
    }
}
