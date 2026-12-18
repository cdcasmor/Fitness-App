import Foundation
import SwiftData

/// Daily readiness score, step count and sleep, recorded whenever Health refreshes (D-56 input history;
/// sleep and 120 days added 18 Dec for personal patterns).
final class DailySignalStore: @unchecked Sendable {
    static let shared = DailySignalStore()
    static let storageName = "monolith.dailySignals.v1"
    static let keepDays = 120

    struct Day: Codable, Equatable, Sendable {
        var readiness: Int?
        var steps: Int?
        var sleepMinutes: Double?
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func all() -> [String: Day] {
        guard let data = defaults.data(forKey: Self.storageName) else { return [:] }
        return (try? JSONDecoder().decode([String: Day].self, from: data)) ?? [:]
    }

    func record(_ date: Date, readiness: Int? = nil, steps: Int? = nil, sleepMinutes: Double? = nil, now: Date = .now) {
        var map = all()
        var day = map[Self.dayKey(date)] ?? Day()
        if let readiness { day.readiness = readiness }
        if let steps { day.steps = steps }
        if let sleepMinutes { day.sleepMinutes = sleepMinutes }
        map[Self.dayKey(date)] = day
        let cutoff = Self.dayKey(now.addingTimeInterval(-Double(Self.keepDays) * 86_400))
        map = map.filter { $0.key >= cutoff }
        if let data = try? JSONEncoder().encode(map) { defaults.set(data, forKey: Self.storageName) }
    }

    /// The recorded day for a date, if any.
    func day(_ date: Date) -> Day? { all()[Self.dayKey(date)] }

    /// The last `days` days ending today, oldest first.
    func last(_ days: Int, now: Date = .now) -> [Day] {
        let map = all()
        return (0..<days).reversed().map { back in
            map[Self.dayKey(now.addingTimeInterval(-Double(back) * 86_400))] ?? Day()
        }
    }
}

/// Snoozed rules ("Not now" = 7 days) and the open walk finisher count.
enum CoachingState {
    static let snoozeStore = "monolith.coachSnoozed.v1"
    static let walksKey = "monolith.coachWalksRemaining"

    static func snoozed(_ d: UserDefaults = .standard) -> [CoachingRules.Rule: Date] {
        let raw = d.dictionary(forKey: snoozeStore) as? [String: Double] ?? [:]
        var out: [CoachingRules.Rule: Date] = [:]
        for (k, v) in raw { if let r = CoachingRules.Rule(rawValue: k) { out[r] = Date(timeIntervalSince1970: v) } }
        return out
    }

    static func snooze(_ rule: CoachingRules.Rule, now: Date = .now, _ d: UserDefaults = .standard) {
        var raw = d.dictionary(forKey: snoozeStore) as? [String: Double] ?? [:]
        raw[rule.rawValue] = now.addingTimeInterval(Double(CoachingRules.snoozeDays) * 86_400).timeIntervalSince1970
        d.set(raw, forKey: snoozeStore)
    }
}

/// Builds the rules' inputs from local logs, the program and the daily signal history.
@MainActor
enum CoachingSignals {
    static func inputs(profile: Profile, program: TrainingProgram?, logs: [WorkoutLog], now: Date = .now,
                       store: DailySignalStore = .shared) -> CoachingRules.Inputs {
        let days = store.last(7, now: now)
        var i = CoachingRules.Inputs()
        i.readiness = days.map(\.readiness)
        i.steps = days.compactMap(\.steps)
        i.stepGoal = profile.dailySteps
        i.plannedPerWeek = profile.daysPerWeek
        i.snoozedUntil = CoachingState.snoozed()
        i.now = now
        i.nextWeekIsDeload = ProgramStore.nextWeek(after: profile.week) == ProgramTemplate.totalWeeks

        let ordered = logs.sorted { $0.endedAt < $1.endedAt }
        i.sessions = ordered.suffix(12).filter { !$0.sets.isEmpty }.map { log in
            let targets = rpeTargets(program, week: log.weekNumber, sessionIndex: log.sessionIndex)
            return CoachingRules.Session(
                day: log.endedAt, sessionIndex: log.sessionIndex,
                avgRpe: log.sets.isEmpty ? nil : log.sets.map(\.rpe).reduce(0, +) / Double(log.sets.count),
                rpeTarget: targets.isEmpty ? nil : targets.reduce(0, +) / Double(targets.count),
                difficulty: log.difficultyRaw.flatMap(Difficulty.init(rawValue:)),
                soreness: log.sorenessRaw.flatMap(Soreness.init(rawValue:)),
                jointPainExerciseId: log.jointPainExerciseId,
                exerciseIds: Array(Set(log.sets.map(\.exerciseId))))
        }

        let cal = Calendar.current
        // Only judge missed weeks once there are two full weeks of history.
        let twoWeeksAgo = cal.dateInterval(of: .weekOfYear, for: now.addingTimeInterval(-14 * 86_400))?.start ?? now
        let hasHistory = (ordered.first?.endedAt ?? now) < twoWeeksAgo
        if hasHistory {
            var counts: [Int] = []
            for back in [2, 1] {
                let ref = cal.date(byAdding: .weekOfYear, value: -back, to: now) ?? now
                counts.append(ordered.filter { cal.isDate($0.endedAt, equalTo: ref, toGranularity: .weekOfYear) }.count)
            }
            i.completedLastTwoWeeks = counts
        }

        if let program, let week = program.sortedWeeks.first(where: { $0.weekNumber == profile.week }) {
            let days = week.sortedDays
            let today = ScheduleNav.today(completed: profile.completedSessions, count: days.count)
            if days.indices.contains(today), ActivityPhoto.forSessionLabel(days[today].label) == .liftLower {
                i.nextLowerSessionIndex = days[today].sessionIndex
            }
        }
        return i
    }

    private static func rpeTargets(_ program: TrainingProgram?, week: Int, sessionIndex: Int) -> [Double] {
        guard let w = program?.sortedWeeks.first(where: { $0.weekNumber == week }),
              let d = w.sortedDays.first(where: { $0.sessionIndex == sessionIndex }) else { return [] }
        return d.sortedExercises.map(\.rpeTarget)
    }
}
