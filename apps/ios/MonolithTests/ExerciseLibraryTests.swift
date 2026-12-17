import Testing
@testable import Monolith

/// D-61: the generated library keeps existing exercises (history, PRs, template swaps) and is complete.
struct ExerciseLibraryTests {
    @Test func existingExercisesStayFirstAndInOrder() {
        let legacy = ["bench_bb", "bench_db", "incline_db", "chest_press_m", "pushup", "ohp_bb", "ohp_db", "row_bb",
                      "row_cable", "row_db", "pulldown", "pullup", "squat_bb", "goblet_db", "leg_press", "deadlift_bb",
                      "rdl_bb", "rdl_db", "split_squat_db", "curl_db", "curl_cable", "pushdown", "lateral_db",
                      "lateral_cable", "calf_m"]
        #expect(ExerciseCatalog.all.prefix(legacy.count).map(\.id) == legacy)
        #expect(ExerciseCatalog.all.count >= 80)
    }

    @Test func everyExerciseHasInfoAndCues() {
        for ex in ExerciseCatalog.all {
            #expect(ExerciseCatalog.info[ex.id] != nil, "\(ex.id) info")
            #expect(ExerciseCues.cue(ex.id)?.cues.count == 3, "\(ex.id) cues")
        }
    }

    @Test func fullGymTemplateIsUnchangedAndHomeTemplatesFitTheirEquipment() {
        // Swaps pick the first alternative and new exercises come after the old ones, so a full gym sees no change.
        let gym = ProgramTemplate.build(owned: Set(Equipment.allCases)).map(\.exerciseId)
        #expect(gym.allSatisfy { ExerciseCatalog.info[$0]?.since == 1 })
        // With dumbbells only, the new library now has an option for every slot (before, cable pushdowns and
        // machine calf raises stayed in even though they couldn't be done).
        let home = ProgramTemplate.build(owned: [.dumbbell, .bodyweight]).compactMap { ExerciseCatalog.exercise($0.exerciseId) }
        #expect(home.allSatisfy { [.dumbbell, .bodyweight].contains($0.equipment) })
    }
}
