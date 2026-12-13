import DesignSystem
import SwiftData
import SwiftUI

@main
struct MonolithApp: App {
    init() { MonoFonts.register() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [Profile.self, PlannedExercise.self, WorkoutLog.self, FoodEntry.self])
    }
}
