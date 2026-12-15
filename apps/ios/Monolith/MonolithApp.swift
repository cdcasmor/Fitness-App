import DesignSystem
import SwiftData
import SwiftUI

@main
struct MonolithApp: App {
    init() { MonoFonts.register(); MonoSegmentedAppearance.apply() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [
            Profile.self,
            TrainingProgram.self,
            ProgramWeek.self,
            ProgramDay.self,
            PlannedExercise.self,
            PendingNsodSync.self,
            WorkoutLog.self,
            FoodEntry.self,
            CustomFood.self,
            QuickSessionLog.self
        ])
    }
}
