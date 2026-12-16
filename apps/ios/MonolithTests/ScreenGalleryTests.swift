import SwiftData
import SwiftUI
import UIKit
import XCTest
@testable import Monolith

/// Renders the main screens with fake data into PNGs so design changes can be reviewed from CI
/// (artifact "screen-gallery"). Writes only when SCREEN_GALLERY_DIR is set; always passes otherwise.
@MainActor
final class ScreenGalleryTests: XCTestCase {
    func testRenderMainScreens() throws {
        guard let dir = ProcessInfo.processInfo.environment["SCREEN_GALLERY_DIR"], !dir.isEmpty else { return }
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

        let container = try ModelContainer(
            for: Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self, PlannedExercise.self,
            PendingNsodSync.self, WorkoutLog.self, FoodEntry.self, CustomFood.self, QuickSessionLog.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let profile = Profile(experience: .intermediate, daysPerWeek: 4, timezoneId: "Europe/London", units: .metric,
                              equipment: Equipment.allCases)
        profile.displayName = "Test Athlete"
        profile.kcalTarget = 2700
        profile.proteinTargetG = 180
        context.insert(profile)
        ProgramStore.ensureSixWeekProgram(in: context, profile: profile)
        let set1 = LoggedSet(exerciseId: "bench_bb", setIndex: 0, loadKg: 80, reps: 8, rpe: 8)
        context.insert(WorkoutLog(sessionLabel: "Upper A", startedAt: .now.addingTimeInterval(-86_400),
                                  endedAt: .now.addingTimeInterval(-82_800), sets: [set1]))
        context.insert(FoodEntry(name: "Chicken and rice", kcal: 650, proteinG: 55, carbsG: 70, fatG: 12))
        try context.save()

        let screens: [(String, AnyView)] = [
            ("1-dashboard", AnyView(NavigationStack { CommandCenterView(profile: profile) })),
            ("2-library", AnyView(NavigationStack { LibraryView(profile: profile) })),
            ("3-nutrition", AnyView(NavigationStack { NutritionView(profile: profile) })),
            ("4-profile", AnyView(NavigationStack { ProfileView(profile: profile) })),
        ]
        for (name, view) in screens {
            let host = UIHostingController(rootView: view.modelContainer(container).preferredColorScheme(.dark))
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 2200))
            window.rootViewController = host
            window.makeKeyAndVisible()
            RunLoop.main.run(until: Date().addingTimeInterval(1.5))
            let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
                window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            }
            try image.pngData()?.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
            window.isHidden = true
        }
    }
}
