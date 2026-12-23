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

    static var modelTypes: [any PersistentModel.Type] { MonolithSchemaV1.models }

    static func makeContainer(inMemory: Bool) -> ModelContainer {
        LocalStore.open(inMemory: inMemory)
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
        UserDefaults.standard.set(ProcessInfo.processInfo.arguments.contains("-uiTestingProgramPreview"),
                                  forKey: ProgramPreviewSheet.pendingKey)
        ActiveSessionStore.shared.clear() // a workout left open by an earlier test must not leak into this one
        ProgramStore.ensureSixWeekProgram(in: context, profile: profile)
        ProgramSchedule.refresh(in: context)
        let set1 = LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 8, rpe: 8)
        context.insert(WorkoutLog(sessionLabel: "Upper A", startedAt: .now.addingTimeInterval(-86_400),
                                  endedAt: .now.addingTimeInterval(-82_800), sets: [set1]))
        try? context.save()
        ScheduleStore.shared.refresh(profile: profile, in: context)
        // Always a training day, whichever weekday the tests run on.
        ScheduleStore.shared.update(profile) { week, calendar in
            let today = TrainingWeek.weekday(.now, calendar)
            week.setTrainingDays(Set((0..<profile.daysPerWeek).map { (today + $0) % 7 }))
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestingUnfinishedWorkout") {
            ActiveSessionStore.shared.save(ActiveSessionSnapshot(
                sessionIndex: 0, label: "UPPER A", startedAt: .now.addingTimeInterval(-600), soreness: .none, mobility: false,
                accumulatedRestSeconds: 0, restEnds: nil, expandedOrder: nil, exercises: []))
        }
        return container
    }
}
