import DesignSystem
import SwiftData
import SwiftUI

@main
struct MonolithApp: App {
    private let container: ModelContainer

    init() {
        // Lock Screen buttons pressed with no workout open end the leftover Live Activity.
        WorkoutCommand.onUnhandled = { WorkoutLiveActivityManager.endIfOrphaned() }
        MonoFonts.register()
        MonoSegmentedAppearance.apply()
        container = UITestSeed.isActive ? UITestSeed.makeContainer() : Self.makeContainer(inMemory: false)
    }

    static let modelTypes: [any PersistentModel.Type] = [
        Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self, PlannedExercise.self,
        PendingNsodSync.self, WorkoutLog.self, FoodEntry.self, CustomFood.self, QuickSessionLog.self,
    ]

    static func makeContainer(inMemory: Bool) -> ModelContainer {
        // swiftlint:disable:next force_try
        try! ModelContainer(for: Schema(modelTypes), configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(container)
    }
}

/// UI tests only (launch argument `-uiTesting`): fresh in-memory store with a fake athlete
/// (no real data, no sign-in, no network sync) so the test can tap through every screen.
@MainActor
enum UITestSeed {
    static var isActive: Bool { ProcessInfo.processInfo.arguments.contains("-uiTesting") }

    static func makeContainer() -> ModelContainer {
        let container = MonolithApp.makeContainer(inMemory: true)
        let context = container.mainContext
        let profile = Profile(experience: .intermediate, daysPerWeek: 4, timezoneId: "Europe/London", units: .metric,
                              equipment: Equipment.allCases)
        profile.displayName = "Test Athlete"
        profile.kcalTarget = 2700
        profile.proteinTargetG = 180
        context.insert(profile)
        ProgramStore.ensureSixWeekProgram(in: context, profile: profile)
        ProgramSchedule.refresh(in: context)
        let set1 = LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 8, rpe: 8)
        context.insert(WorkoutLog(sessionLabel: "Upper A", startedAt: .now.addingTimeInterval(-86_400),
                                  endedAt: .now.addingTimeInterval(-82_800), sets: [set1]))
        try? context.save()
        return container
    }
}
