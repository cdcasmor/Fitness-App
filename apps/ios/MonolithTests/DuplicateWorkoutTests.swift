import Foundation
import SwiftData
import Testing
@testable import Monolith

/// Tester bug (17 Dec): a finished workout was saved again as "in progress" and later logged a second,
/// hours-long copy. And: rebuilding a program keeps a workout already done today.
@MainActor
struct DuplicateWorkoutTests {
    // Keep the container alive for the whole test; a context alone doesn't retain it.
    private let container = MonolithApp.makeContainer(inMemory: true)
    private func context() -> ModelContext { container.mainContext }

    @Test func aWorkoutAlreadyInHistoryIsRecognised() {
        let ctx = context()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(!WorkoutFinisher.isAlreadyLogged(startedAt: start, in: ctx))
        ctx.insert(WorkoutLog(sessionLabel: "Upper", startedAt: start, endedAt: start.addingTimeInterval(2160), sets: []))
        #expect(WorkoutFinisher.isAlreadyLogged(startedAt: start, in: ctx))
        #expect(WorkoutFinisher.isAlreadyLogged(startedAt: start.addingTimeInterval(0.4), in: ctx))
        #expect(!WorkoutFinisher.isAlreadyLogged(startedAt: start.addingTimeInterval(3600), in: ctx))
    }

    @Test func trainedTodayCountsOnlyToday() {
        let ctx = context()
        let profile = Profile(experience: .intermediate, daysPerWeek: 4, timezoneId: "Europe/London", units: .metric,
                              equipment: Equipment.allCases)
        ctx.insert(profile)
        let now = Date()
        ctx.insert(WorkoutLog(sessionLabel: "Old", startedAt: now.addingTimeInterval(-3 * 86_400),
                              endedAt: now.addingTimeInterval(-3 * 86_400 + 1800), sets: []))
        #expect(!ProgramGenerator.trainedToday(profile: profile, in: ctx, now: now))
        let calendar = NutritionDays.calendar(profile.timeZone)
        let earlier = max(calendar.startOfDay(for: now).addingTimeInterval(60), now.addingTimeInterval(-60))
        ctx.insert(WorkoutLog(sessionLabel: "Today", startedAt: earlier, endedAt: now, sets: []))
        #expect(ProgramGenerator.trainedToday(profile: profile, in: ctx, now: now))
    }
}
