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
        let set2 = LoggedSet(exerciseId: "goblet_db", setIndex: 0, loadKg: 32, reps: 10, rpe: 8)
        context.insert(WorkoutLog(sessionLabel: "Upper A", startedAt: .now.addingTimeInterval(-86_400),
                                  endedAt: .now.addingTimeInterval(-82_800), sets: [set1, set2]))
        context.insert(FoodEntry(name: "Chicken and rice", kcal: 650, proteinG: 55, carbsG: 70, fatG: 12))
        try context.save()

        let goblet = ExerciseCatalog.exercise("goblet_db") ?? ExerciseCatalog.all[0]
        let screens: [(String, AnyView)] = [
            ("1-dashboard", AnyView(NavigationStack { CommandCenterView(profile: profile) })),
            ("2-library", AnyView(NavigationStack { LibraryView(profile: profile) })),
            ("3-nutrition", AnyView(NavigationStack { NutritionView(profile: profile) })),
            ("4-profile", AnyView(NavigationStack { ProfileView(profile: profile) })),
            ("5-exercises", AnyView(NavigationStack { LibraryView(profile: profile, initialMode: .exercises) })),
            ("5b-exercises-filtered", AnyView(NavigationStack {
                ScrollView {
                    ExerciseEncyclopediaSection(query: "", initialEquipment: .dumbbell).padding()
                }.monoScreen()
            })),
            ("6-exercise-detail", AnyView(NavigationStack { ExerciseDetailView(exercise: goblet) })),
        ]
        for (name, view) in screens {
            try render(view, named: name, container: container, dir: dir)
        }

        // Verify adding an exercise from the encyclopedia appends it to today's workout (Block 2).
        XCTAssertTrue(ExerciseEncyclopedia.addToToday(exerciseId: goblet.id, profile: profile, in: context))
        try render(
            AnyView(NavigationStack { WorkoutDetailView(profile: profile, sessionIndex: 0) }),
            named: "7-today-after-add",
            container: container,
            dir: dir
        )
    }

    private func render(_ view: AnyView, named name: String, container: ModelContainer, dir: String) throws {
        let host = UIHostingController(rootView: view.modelContainer(container).preferredColorScheme(.dark))
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene.map { UIWindow(windowScene: $0) } ?? UIWindow()
        window.frame = CGRect(x: 0, y: 0, width: 393, height: 2200)
        window.rootViewController = host
        window.makeKeyAndVisible()
        host.view.frame = window.bounds
        host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(2))
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { ctx in
            host.view.layer.render(in: ctx.cgContext)
        }
        try image.pngData()?.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        window.isHidden = true
    }
}
