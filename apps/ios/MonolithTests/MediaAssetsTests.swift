import Foundation
import Testing
import UIKit
@testable import Monolith

struct MediaAssetsTests {
    @Test func sessionLabelsMapToExpectedWorkoutHeroes() {
        #expect(MediaAssets.workoutHero(forSessionLabel: "UPPER A") == "hero_upper_a")
        #expect(MediaAssets.workoutHero(forSessionLabel: "LOWER A") == "hero_lower_a")
        #expect(MediaAssets.workoutHero(forSessionLabel: "UPPER B") == "hero_upper_b")
        #expect(MediaAssets.workoutHero(forSessionLabel: "LOWER B") == "hero_lower_b")
    }

    @Test func sessionHeroLookupIsCaseAndWhitespaceInsensitiveWithFallback() {
        #expect(MediaAssets.workoutHero(forSessionLabel: "  upper a ") == "hero_upper_a")
        #expect(MediaAssets.workoutHero(forSessionLabel: "lower b") == "hero_lower_b")
        // Unknown labels use the activity photo when bundled (D-54), else the generic hero.
        #expect(["hero_library_today", "act_lift_upper"].contains(MediaAssets.workoutHero(forSessionLabel: "CUSTOM SESSION")))
        #expect(["hero_library_today", "act_lift_upper"].contains(MediaAssets.workoutHero(forSessionLabel: "")))
    }

    @Test func everyProgramSessionResolvesToNamedHero() {
        for session in ProgramTemplate.sessions {
            let hero = MediaAssets.workoutHero(forSessionLabel: session.label)
            #expect(hero != MediaAssets.libraryTodayHero)
            #expect(MediaAssets.allHeroNames.contains(hero))
        }
    }

    @Test func everyCatalogExerciseResolvesToItsId() {
        #expect(ExerciseCatalog.all.count >= 25) // D-61 library grows; images fall back when missing
        for exercise in ExerciseCatalog.all {
            #expect(MediaAssets.exerciseThumbnail(forExerciseId: exercise.id) == exercise.id)
        }
        #expect(MediaAssets.exerciseThumbnail(forExerciseId: "unknown_exercise") == nil)
        #expect(MediaAssets.exerciseThumbnail(forExerciseId: "") == nil)
    }

    @Test func allWorkoutHeroesAreBundledInAssetCatalog() {
        let bundle = Bundle(for: BundleProbe.self)
        for hero in MediaAssets.allHeroNames {
            let img = UIImage(named: hero, in: .main, with: nil)
                ?? UIImage(named: hero, in: bundle, with: nil)
            #expect(img != nil, "Missing hero asset in bundle: \(hero)")
        }
    }

    @Test func generatedExerciseThumbnailsAreBundledInAssetCatalog() {
        let generated = [
            "bench_bb", "bench_db", "incline_db", "chest_press_m", "pushup",
            "row_bb", "pulldown", "pullup", "goblet_db",
            "rdl_bb", "rdl_db", "curl_db", "curl_cable", "lateral_db"
        ]
        let bundle = Bundle(for: BundleProbe.self)
        for id in generated {
            let img = UIImage(named: id, in: .main, with: nil)
                ?? UIImage(named: id, in: bundle, with: nil)
            #expect(img != nil, "Missing exercise thumbnail in bundle: \(id)")
        }
    }
}

private final class BundleProbe {}
