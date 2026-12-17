import Foundation

/// D-56 coaching rules: pure, deterministic, no AI. Looks at multi-day patterns and proposes ONE
/// change to the coming week; nothing changes until the user taps Apply. Ground truth: CoachingRulesTests.
enum CoachingRules {
    enum Rule: String, CaseIterable, Codable, Sendable {
        case c1EarlyDeload, c2LowReadinessHard, c3ReadyAndEasy, c4HighStepsBeforeLegs
        case c5LowSteps, c6JointPain, c7VerySore, c8TooEasyStreak, c9MissedSessions
    }

    enum Action: Equatable, Sendable {
        /// Next week: −1 set (min 2) and −10% load on every exercise.
        case deloadNextWeek
        /// Next week: −1 set (min 2) on blocks 2–3.
        case accessoriesMinusOneSet
        /// Next week: load × (1 + pct/100) on block 1, rounded to the equipment increment.
        case mainLiftsLoadUp(pct: Double)
        /// The next lower-body session: −1 set (min 2) on blocks 2–3.
        case legAccessoriesMinusOneSet(sessionIndex: Int)
        /// Optional 10-minute zone-2 walk after the next 3 sessions (no lifting change).
        case addWalks(count: Int)
        /// Swap the exercise for its top alternative for the rest of the block.
        case swapExercise(exerciseId: String)
        /// Next week: −1 set (min 2) on every exercise of these sessions.
        case sessionsMinusOneSet(sessionIndices: [Int])
        /// Next week: +1 set (max 5) on the first two exercises of every session.
        case firstTwoPlusOneSet
        /// Opens Change program with one fewer training day.
        case fewerDays
    }

    struct Suggestion: Equatable, Sendable {
        let rule: Rule
        let title: String
        let reason: String
        let action: Action
    }

    /// One finished session as the rules see it.
    struct Session: Equatable, Sendable {
        var day: Date
        var sessionIndex: Int
        var avgRpe: Double?
        var rpeTarget: Double?
        var difficulty: Difficulty?
        var soreness: Soreness?
        var jointPainExerciseId: String?
        var exerciseIds: [String]
    }

    struct Inputs: Equatable, Sendable {
        /// Daily readiness scores, oldest first, last 7 days (nil = no score that day).
        var readiness: [Int?] = []
        /// Daily steps, oldest first, last 7 days.
        var steps: [Int] = []
        var stepGoal: Int = 8000
        /// Finished program sessions, oldest first.
        var sessions: [Session] = []
        /// Completed sessions in each of the last two full weeks, older first.
        var completedLastTwoWeeks: [Int] = []
        var plannedPerWeek: Int = 4
        /// Session index of the next lower-body session, when the next session is one.
        var nextLowerSessionIndex: Int?
        /// The coming week is already a deload (no load-up or deload suggestions then).
        var nextWeekIsDeload = false
        var snoozedUntil: [Rule: Date] = [:]
        var now: Date = .now
    }

    static let snoozeDays = 7
    static let recoverMax = 53
    static let moderateMax = 63

    /// Highest-priority suggestion that fires and isn't snoozed. Safety first, then recovery, then progress.
    static func evaluate(_ i: Inputs) -> Suggestion? {
        let order: [(Inputs) -> Suggestion?] = [c6, c1, c2, c7, c4, c9, c3, c8, c5]
        for rule in order {
            if let s = rule(i), (i.snoozedUntil[s.rule] ?? .distantPast) <= i.now { return s }
        }
        return nil
    }

    static func c1(_ i: Inputs) -> Suggestion? {
        guard !i.nextWeekIsDeload else { return nil }
        let last5 = i.readiness.suffix(5).compactMap { $0 }
        guard last5.filter({ $0 <= recoverMax }).count >= 3 else { return nil }
        return .init(rule: .c1EarlyDeload, title: "Bring your deload forward",
                     reason: "Readiness was in RECOVER on 3 of the last 5 days.", action: .deloadNextWeek)
    }

    static func c2(_ i: Inputs) -> Suggestion? {
        let low = i.readiness.suffix(7).compactMap { $0 }.filter { $0 <= moderateMax }.count
        guard low >= 4, let over = averageOverTarget(i.sessions.suffix(2)), over >= 1 else { return nil }
        return .init(rule: .c2LowReadinessHard, title: "Trim accessories next week",
                     reason: "Readiness was low on \(low) of 7 days and your last 2 sessions felt harder than planned.",
                     action: .accessoriesMinusOneSet)
    }

    static func c3(_ i: Inputs) -> Suggestion? {
        let week = i.readiness.suffix(7)
        guard !i.nextWeekIsDeload, week.count == 7, week.allSatisfy({ ($0 ?? 0) >= moderateMax + 1 }),
              i.sessions.count >= 3, let over = averageOverTarget(i.sessions.suffix(3)), over <= -1.5
        else { return nil }
        return .init(rule: .c3ReadyAndEasy, title: "Add 2.5% to your main lifts",
                     reason: "Readiness has been high all week and your last 3 sessions felt easy.",
                     action: .mainLiftsLoadUp(pct: 2.5))
    }

    static func c4(_ i: Inputs) -> Suggestion? {
        guard let lower = i.nextLowerSessionIndex, i.stepGoal > 0 else { return nil }
        let high = i.steps.suffix(3).filter { Double($0) >= 1.5 * Double(i.stepGoal) }.count
        guard high >= 2 else { return nil }
        return .init(rule: .c4HighStepsBeforeLegs, title: "Lighter leg accessories next session",
                     reason: "You walked 1.5× your step goal on \(high) of the last 3 days before a leg day.",
                     action: .legAccessoriesMinusOneSet(sessionIndex: lower))
    }

    static func c5(_ i: Inputs) -> Suggestion? {
        guard i.steps.count >= 7, i.stepGoal > 0 else { return nil }
        let avg = Double(i.steps.suffix(7).reduce(0, +)) / 7
        guard avg < 0.6 * Double(i.stepGoal) else { return nil }
        return .init(rule: .c5LowSteps, title: "Add an easy walk after training",
                     reason: "Your steps averaged \(Int(avg)) a day this week, under 60% of your goal.",
                     action: .addWalks(count: 3))
    }

    static func c6(_ i: Inputs) -> Suggestion? {
        let last2 = Array(i.sessions.suffix(2))
        guard last2.count == 2, let id = last2[1].jointPainExerciseId, last2[0].jointPainExerciseId == id
        else { return nil }
        return .init(rule: .c6JointPain, title: "Swap a painful exercise",
                     reason: "You reported joint pain on the same exercise in your last 2 sessions.",
                     action: .swapExercise(exerciseId: id))
    }

    static func c7(_ i: Inputs) -> Suggestion? {
        let cal = Calendar.current
        let week = i.sessions.filter { cal.isDate($0.day, equalTo: i.now, toGranularity: .weekOfYear) }
        let sore = week.filter { $0.soreness == .verySore }
        guard sore.count >= 2 else { return nil }
        let indices = Array(Set(sore.map(\.sessionIndex))).sorted()
        return .init(rule: .c7VerySore, title: "Ease off sore sessions next week",
                     reason: "You were very sore before \(sore.count) sessions this week.",
                     action: .sessionsMinusOneSet(sessionIndices: indices))
    }

    static func c8(_ i: Inputs) -> Suggestion? {
        let last3 = i.sessions.suffix(3)
        guard last3.count == 3, last3.allSatisfy({ $0.difficulty == .tooEasy }) else { return nil }
        return .init(rule: .c8TooEasyStreak, title: "Add a set to your first two exercises",
                     reason: "Your last 3 sessions all felt too easy.", action: .firstTwoPlusOneSet)
    }

    static func c9(_ i: Inputs) -> Suggestion? {
        guard i.plannedPerWeek > 1, i.completedLastTwoWeeks.count == 2,
              i.completedLastTwoWeeks.allSatisfy({ Double($0) < Double(i.plannedPerWeek) / 2 }) else { return nil }
        return .init(rule: .c9MissedSessions, title: "Try \(i.plannedPerWeek - 1) days a week",
                     reason: "You finished fewer than half of your planned sessions 2 weeks running.",
                     action: .fewerDays)
    }

    /// Mean of (avg RPE − target) over sessions that have both; nil when none do.
    static func averageOverTarget<S: Sequence>(_ sessions: S) -> Double? where S.Element == Session {
        let diffs = sessions.compactMap { s -> Double? in
            guard let rpe = s.avgRpe, let target = s.rpeTarget else { return nil }
            return rpe - target
        }
        return diffs.isEmpty ? nil : diffs.reduce(0, +) / Double(diffs.count)
    }
}
