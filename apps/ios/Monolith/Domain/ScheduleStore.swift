import Foundation
import Observation
import SwiftData

/// Holds the current `TrainingWeek`. Kept outside SwiftData on purpose: no change to the user's workout
/// database, and with nothing saved (tests, a brand-new install before launch) every caller falls back to
/// the old position-based week. Mutated on the main actor only.
@Observable
final class ScheduleStore: @unchecked Sendable {
    static let shared = ScheduleStore()
    static let storageName = "monolith.trainingWeek.v1"

    private var saved: TrainingWeek?
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        saved = defaults.data(forKey: Self.storageName).flatMap { try? JSONDecoder().decode(TrainingWeek.self, from: $0) }
    }

    static func owner(_ profile: Profile) -> Double { profile.createdAt.timeIntervalSince1970 }

    /// The saved week, only when it belongs to this profile.
    func week(for profile: Profile) -> TrainingWeek? {
        guard let saved, abs(saved.owner - Self.owner(profile)) < 0.001 else { return nil }
        return saved
    }

    @MainActor
    func save(_ week: TrainingWeek) {
        guard week != saved else { return }
        saved = week
        if let data = try? JSONEncoder().encode(week) { defaults.set(data, forKey: Self.storageName) }
    }

    /// Creates the week on first run and rolls it over when it's finished. Safe to call often.
    @MainActor
    func refresh(profile: Profile, in context: ModelContext, now: Date = .now) {
        let calendar = NutritionDays.calendar(profile.timeZone)
        var week: TrainingWeek
        if let current = self.week(for: profile) {
            week = current
        } else {
            let labels = ProgramSchedule.sessions().map { $0.label.lowercased() }
            let logs = ((try? context.fetch(FetchDescriptor<WorkoutLog>())) ?? []).compactMap { log in
                labels.firstIndex(of: log.sessionLabel.lowercased()).map { TrainingWeek.Logged(startedAt: log.startedAt, sessionIndex: $0) }
            }
            week = .initial(owner: Self.owner(profile), completed: profile.completedSessions, perWeek: profile.daysPerWeek,
                            logs: logs, now: now, calendar: calendar)
        }
        week.refresh(perWeek: profile.daysPerWeek, counter: profile.completedSessions, now: now, calendar: calendar)
        save(week)
    }

    /// The cloud copy moved the program on another phone: rebuild the week from history, keep the training days.
    @MainActor
    func rebuild(profile: Profile, in context: ModelContext) {
        guard let old = week(for: profile) else { return }
        saved = nil
        refresh(profile: profile, in: context)
        update(profile) { week, _ in week.setTrainingDays(Set(old.trainingDays)) }
    }

    /// Applies a change to this profile's week, if there is one.
    @MainActor
    func update(_ profile: Profile, _ change: (inout TrainingWeek, Calendar) -> Void) {
        guard var week = week(for: profile) else { return }
        change(&week, NutritionDays.calendar(profile.timeZone))
        save(week)
    }

    /// A finished program workout: counts it in the week and moves the program on.
    @MainActor
    func finished(sessionIndex: Int, profile: Profile, now: Date = .now) {
        guard week(for: profile) != nil else { profile.completedSessions += 1; return }
        update(profile) { week, calendar in
            profile.completedSessions = week.finish(sessionIndex: sessionIndex, counter: profile.completedSessions,
                                                    count: ProgramSchedule.count, now: now, calendar: calendar)
        }
    }

    /// Skips a session (today's by default) without counting it as done.
    @MainActor
    func skip(_ target: Int? = nil, profile: Profile, now: Date = .now) {
        guard week(for: profile) != nil else {
            profile.completedSessions = ScheduleNav.skipToday(completed: profile.completedSessions)
            return
        }
        update(profile) { week, _ in
            profile.completedSessions = week.skip(target ?? profile.completedSessions, counter: profile.completedSessions)
        }
        refreshAfterChoice(profile, now: now)
    }

    @MainActor
    func dropLast(profile: Profile, now: Date = .now) {
        update(profile) { week, calendar in
            week.dropLast(counter: profile.completedSessions, count: ProgramSchedule.count, now: now, calendar: calendar)
        }
        refreshAfterChoice(profile, now: now)
    }

    @MainActor
    func repeatWeek(easy: Bool, profile: Profile, now: Date = .now) {
        update(profile) { week, calendar in
            profile.completedSessions = week.repeatWeek(easy: easy, now: now, calendar: calendar)
        }
    }

    /// A new, regenerated or imported program starts its own week 1 today.
    @MainActor
    func startProgram(profile: Profile, trainedToday: Bool, now: Date = .now) {
        save(.fresh(owner: Self.owner(profile), perWeek: profile.daysPerWeek, completed: profile.completedSessions,
                    trainedToday: trainedToday, now: now, calendar: NutritionDays.calendar(profile.timeZone)))
    }

    @MainActor
    private func refreshAfterChoice(_ profile: Profile, now: Date) {
        update(profile) { week, calendar in
            // Dropping can leave the next counter on a skipped session (the week's last one).
            if week.skippedAhead.contains(profile.completedSessions) {
                profile.completedSessions = week.next(after: profile.completedSessions)
            }
            week.refresh(perWeek: profile.daysPerWeek, counter: profile.completedSessions, now: now, calendar: calendar)
        }
    }
}
