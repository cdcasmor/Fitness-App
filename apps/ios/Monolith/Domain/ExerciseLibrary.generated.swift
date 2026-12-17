// GENERATED from packages/exercises/src/library.json by packages/exercises/scripts/build.mjs.
// Do not edit by hand: edit the JSON and run `pnpm --filter @monolith/exercises build`. (D-61)
// Generated data files are exempt from the 200-line rule (CONVENTIONS.md).
// swiftlint:disable line_length file_length
import Foundation

enum Pattern: String, Codable, CaseIterable, Sendable {
    case horizontalPush
    case verticalPush
    case horizontalPull
    case verticalPull
    case squat
    case hinge
    case lunge
    case elbowFlexion
    case elbowExtension
    case lateralRaise
    case calf
    case hipThrust
    case kneeFlexion
    case kneeExtension
    case chestFly
    case rearDelt
    case core

    var label: String {
        switch self {
        case .horizontalPush: "HORIZONTAL PRESS"
        case .verticalPush: "VERTICAL PRESS"
        case .horizontalPull: "HORIZONTAL PULL"
        case .verticalPull: "VERTICAL PULL"
        case .squat: "SQUAT"
        case .hinge: "HINGE"
        case .lunge: "SINGLE LEG"
        case .elbowFlexion: "ELBOW FLEXION"
        case .elbowExtension: "ELBOW EXTENSION"
        case .lateralRaise: "LATERAL RAISE"
        case .calf: "CALF"
        case .hipThrust: "HIP THRUST"
        case .kneeFlexion: "HAMSTRING CURL"
        case .kneeExtension: "LEG EXTENSION"
        case .chestFly: "CHEST FLY"
        case .rearDelt: "REAR DELT"
        case .core: "CORE"
        }
    }
}

/// Coaching metadata per exercise (muscles, difficulty, limitation tags). See docs/23_EXERCISE_LIBRARY.md.
struct ExerciseInfo: Sendable {
    let since: Int
    let mechanics: String
    let level: String
    let unilateral: Bool
    let fatigue: Int
    let primary: [String]
    let secondary: [String]
    let avoidWith: [String]
}

extension ExerciseCatalog {
    /// Catalogue version this app knows; sent to the API so it only proposes exercises the app has.
    static let version = 2

    static let all: [Exercise] = [
        .init(id: "bench_bb", name: "Barbell Bench Press", pattern: .horizontalPush, equipment: .barbell),
        .init(id: "bench_db", name: "Dumbbell Bench Press", pattern: .horizontalPush, equipment: .dumbbell),
        .init(id: "incline_db", name: "Incline Dumbbell Press", pattern: .horizontalPush, equipment: .dumbbell),
        .init(id: "chest_press_m", name: "Machine Chest Press", pattern: .horizontalPush, equipment: .machine),
        .init(id: "pushup", name: "Push-Up", pattern: .horizontalPush, equipment: .bodyweight),
        .init(id: "ohp_bb", name: "Overhead Press", pattern: .verticalPush, equipment: .barbell),
        .init(id: "ohp_db", name: "Seated Dumbbell Press", pattern: .verticalPush, equipment: .dumbbell),
        .init(id: "row_bb", name: "Barbell Row", pattern: .horizontalPull, equipment: .barbell),
        .init(id: "row_cable", name: "Seated Cable Row", pattern: .horizontalPull, equipment: .cable),
        .init(id: "row_db", name: "One-Arm Dumbbell Row", pattern: .horizontalPull, equipment: .dumbbell),
        .init(id: "pulldown", name: "Lat Pulldown", pattern: .verticalPull, equipment: .cable),
        .init(id: "pullup", name: "Pull-Up", pattern: .verticalPull, equipment: .bodyweight),
        .init(id: "squat_bb", name: "Back Squat", pattern: .squat, equipment: .barbell),
        .init(id: "goblet_db", name: "Goblet Squat", pattern: .squat, equipment: .dumbbell),
        .init(id: "leg_press", name: "Leg Press", pattern: .squat, equipment: .machine),
        .init(id: "deadlift_bb", name: "Deadlift", pattern: .hinge, equipment: .barbell),
        .init(id: "rdl_bb", name: "Romanian Deadlift", pattern: .hinge, equipment: .barbell),
        .init(id: "rdl_db", name: "Dumbbell RDL", pattern: .hinge, equipment: .dumbbell),
        .init(id: "split_squat_db", name: "Dumbbell Split Squat", pattern: .lunge, equipment: .dumbbell),
        .init(id: "curl_db", name: "Dumbbell Curl", pattern: .elbowFlexion, equipment: .dumbbell),
        .init(id: "curl_cable", name: "Cable Curl", pattern: .elbowFlexion, equipment: .cable),
        .init(id: "pushdown", name: "Cable Pushdown", pattern: .elbowExtension, equipment: .cable),
        .init(id: "lateral_db", name: "Dumbbell Lateral Raise", pattern: .lateralRaise, equipment: .dumbbell),
        .init(id: "lateral_cable", name: "Cable Lateral Raise", pattern: .lateralRaise, equipment: .cable),
        .init(id: "calf_m", name: "Machine Calf Raise", pattern: .calf, equipment: .machine),
        .init(id: "incline_bb", name: "Incline Barbell Bench Press", pattern: .horizontalPush, equipment: .barbell),
        .init(id: "close_grip_bench_bb", name: "Close-Grip Bench Press", pattern: .horizontalPush, equipment: .barbell),
        .init(id: "chest_dip", name: "Chest Dip", pattern: .horizontalPush, equipment: .bodyweight),
        .init(id: "incline_press_m", name: "Machine Incline Press", pattern: .horizontalPush, equipment: .machine),
        .init(id: "arnold_db", name: "Arnold Press", pattern: .verticalPush, equipment: .dumbbell),
        .init(id: "landmine_press", name: "Landmine Press", pattern: .verticalPush, equipment: .barbell),
        .init(id: "shoulder_press_m", name: "Machine Shoulder Press", pattern: .verticalPush, equipment: .machine),
        .init(id: "pike_pushup", name: "Pike Push-Up", pattern: .verticalPush, equipment: .bodyweight),
        .init(id: "push_press_bb", name: "Push Press", pattern: .verticalPush, equipment: .barbell),
        .init(id: "chest_supported_row_db", name: "Chest-Supported Dumbbell Row", pattern: .horizontalPull, equipment: .dumbbell),
        .init(id: "tbar_row", name: "T-Bar Row", pattern: .horizontalPull, equipment: .barbell),
        .init(id: "row_m", name: "Machine Row", pattern: .horizontalPull, equipment: .machine),
        .init(id: "inverted_row", name: "Inverted Row", pattern: .horizontalPull, equipment: .bodyweight),
        .init(id: "pendlay_row", name: "Pendlay Row", pattern: .horizontalPull, equipment: .barbell),
        .init(id: "chinup", name: "Chin-Up", pattern: .verticalPull, equipment: .bodyweight),
        .init(id: "pulldown_close", name: "Close-Grip Lat Pulldown", pattern: .verticalPull, equipment: .cable),
        .init(id: "pulldown_single", name: "Single-Arm Lat Pulldown", pattern: .verticalPull, equipment: .cable),
        .init(id: "assisted_pullup_m", name: "Assisted Pull-Up", pattern: .verticalPull, equipment: .machine),
        .init(id: "straight_arm_pulldown", name: "Straight-Arm Pulldown", pattern: .verticalPull, equipment: .cable),
        .init(id: "front_squat_bb", name: "Front Squat", pattern: .squat, equipment: .barbell),
        .init(id: "hack_squat_m", name: "Hack Squat", pattern: .squat, equipment: .machine),
        .init(id: "bodyweight_squat", name: "Bodyweight Squat", pattern: .squat, equipment: .bodyweight),
        .init(id: "bulgarian_db", name: "Bulgarian Split Squat", pattern: .lunge, equipment: .dumbbell),
        .init(id: "walking_lunge_db", name: "Walking Lunge", pattern: .lunge, equipment: .dumbbell),
        .init(id: "reverse_lunge_bw", name: "Reverse Lunge", pattern: .lunge, equipment: .bodyweight),
        .init(id: "stepup_db", name: "Dumbbell Step-Up", pattern: .lunge, equipment: .dumbbell),
        .init(id: "trap_bar_deadlift", name: "Trap-Bar Deadlift", pattern: .hinge, equipment: .barbell),
        .init(id: "good_morning_bb", name: "Good Morning", pattern: .hinge, equipment: .barbell),
        .init(id: "sl_rdl_db", name: "Single-Leg Romanian Deadlift", pattern: .hinge, equipment: .dumbbell),
        .init(id: "sl_rdl_bw", name: "Bodyweight Single-Leg RDL", pattern: .hinge, equipment: .bodyweight),
        .init(id: "back_extension", name: "Back Extension", pattern: .hinge, equipment: .machine),
        .init(id: "cable_pullthrough", name: "Cable Pull-Through", pattern: .hinge, equipment: .cable),
        .init(id: "hip_thrust_bb", name: "Barbell Hip Thrust", pattern: .hipThrust, equipment: .barbell),
        .init(id: "glute_bridge_bw", name: "Glute Bridge", pattern: .hipThrust, equipment: .bodyweight),
        .init(id: "hip_thrust_m", name: "Machine Hip Thrust", pattern: .hipThrust, equipment: .machine),
        .init(id: "leg_curl_lying_m", name: "Lying Leg Curl", pattern: .kneeFlexion, equipment: .machine),
        .init(id: "leg_curl_seated_m", name: "Seated Leg Curl", pattern: .kneeFlexion, equipment: .machine),
        .init(id: "nordic_curl", name: "Nordic Hamstring Curl", pattern: .kneeFlexion, equipment: .bodyweight),
        .init(id: "leg_extension_m", name: "Leg Extension", pattern: .kneeExtension, equipment: .machine),
        .init(id: "fly_db", name: "Dumbbell Fly", pattern: .chestFly, equipment: .dumbbell),
        .init(id: "fly_cable", name: "Cable Fly", pattern: .chestFly, equipment: .cable),
        .init(id: "pec_deck_m", name: "Pec Deck", pattern: .chestFly, equipment: .machine),
        .init(id: "lateral_m", name: "Machine Lateral Raise", pattern: .lateralRaise, equipment: .machine),
        .init(id: "rear_delt_fly_db", name: "Rear Delt Fly", pattern: .rearDelt, equipment: .dumbbell),
        .init(id: "face_pull", name: "Face Pull", pattern: .rearDelt, equipment: .cable),
        .init(id: "reverse_pec_deck_m", name: "Reverse Pec Deck", pattern: .rearDelt, equipment: .machine),
        .init(id: "curl_bb", name: "Barbell Curl", pattern: .elbowFlexion, equipment: .barbell),
        .init(id: "hammer_db", name: "Hammer Curl", pattern: .elbowFlexion, equipment: .dumbbell),
        .init(id: "incline_curl_db", name: "Incline Dumbbell Curl", pattern: .elbowFlexion, equipment: .dumbbell),
        .init(id: "preacher_curl_m", name: "Machine Preacher Curl", pattern: .elbowFlexion, equipment: .machine),
        .init(id: "skullcrusher_bb", name: "EZ-Bar Skull Crusher", pattern: .elbowExtension, equipment: .barbell),
        .init(id: "overhead_ext_db", name: "Overhead Dumbbell Extension", pattern: .elbowExtension, equipment: .dumbbell),
        .init(id: "overhead_ext_cable", name: "Overhead Cable Extension", pattern: .elbowExtension, equipment: .cable),
        .init(id: "diamond_pushup", name: "Diamond Push-Up", pattern: .elbowExtension, equipment: .bodyweight),
        .init(id: "calf_db", name: "Standing Calf Raise", pattern: .calf, equipment: .dumbbell),
        .init(id: "calf_seated_m", name: "Seated Calf Raise", pattern: .calf, equipment: .machine),
        .init(id: "plank", name: "Plank", pattern: .core, equipment: .bodyweight),
        .init(id: "dead_bug", name: "Dead Bug", pattern: .core, equipment: .bodyweight),
        .init(id: "hanging_leg_raise", name: "Hanging Leg Raise", pattern: .core, equipment: .bodyweight),
        .init(id: "cable_crunch", name: "Cable Crunch", pattern: .core, equipment: .cable),
        .init(id: "ab_wheel", name: "Ab Wheel Rollout", pattern: .core, equipment: .bodyweight),
        .init(id: "pallof_press", name: "Pallof Press", pattern: .core, equipment: .cable),
    ]

    static let info: [String: ExerciseInfo] = [
        "bench_bb": .init(since: 1, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["chest"], secondary: ["triceps", "front delts"], avoidWith: ["shoulder"]),
        "bench_db": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["chest"], secondary: ["triceps", "front delts"], avoidWith: ["shoulder"]),
        "incline_db": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["upper chest"], secondary: ["front delts", "triceps"], avoidWith: ["shoulder"]),
        "chest_press_m": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["chest"], secondary: ["triceps"], avoidWith: []),
        "pushup": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["chest"], secondary: ["triceps", "core"], avoidWith: ["wrist"]),
        "ohp_bb": .init(since: 1, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["shoulders"], secondary: ["triceps", "upper back"], avoidWith: ["shoulder", "lowerBack"]),
        "ohp_db": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["shoulders"], secondary: ["triceps"], avoidWith: ["shoulder"]),
        "row_bb": .init(since: 1, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["lats", "upper back"], secondary: ["biceps", "rear delts"], avoidWith: ["lowerBack"]),
        "row_cable": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["upper back", "lats"], secondary: ["biceps"], avoidWith: []),
        "row_db": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 2, primary: ["lats", "upper back"], secondary: ["biceps"], avoidWith: []),
        "pulldown": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["lats"], secondary: ["biceps", "upper back"], avoidWith: []),
        "pullup": .init(since: 1, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 2, primary: ["lats"], secondary: ["biceps", "upper back"], avoidWith: ["shoulder", "elbow"]),
        "squat_bb": .init(since: 1, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["quads", "glutes"], secondary: ["adductors", "core"], avoidWith: ["knee", "lowerBack"]),
        "goblet_db": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["quads", "glutes"], secondary: ["core"], avoidWith: ["knee"]),
        "leg_press": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["quads", "glutes"], secondary: ["adductors"], avoidWith: ["knee"]),
        "deadlift_bb": .init(since: 1, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["glutes", "hamstrings", "lower back"], secondary: ["upper back", "forearms"], avoidWith: ["lowerBack"]),
        "rdl_bb": .init(since: 1, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["hamstrings", "glutes"], secondary: ["lower back"], avoidWith: ["lowerBack"]),
        "rdl_db": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["hamstrings", "glutes"], secondary: ["lower back"], avoidWith: ["lowerBack"]),
        "split_squat_db": .init(since: 1, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 2, primary: ["quads", "glutes"], secondary: ["adductors"], avoidWith: ["knee"]),
        "curl_db": .init(since: 1, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["biceps"], secondary: ["forearms"], avoidWith: ["elbow"]),
        "curl_cable": .init(since: 1, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["biceps"], secondary: ["forearms"], avoidWith: ["elbow"]),
        "pushdown": .init(since: 1, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["triceps"], secondary: [], avoidWith: ["elbow"]),
        "lateral_db": .init(since: 1, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["side delts"], secondary: [], avoidWith: ["shoulder"]),
        "lateral_cable": .init(since: 1, mechanics: "isolation", level: "beginner", unilateral: true, fatigue: 1, primary: ["side delts"], secondary: [], avoidWith: ["shoulder"]),
        "calf_m": .init(since: 1, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["calves"], secondary: [], avoidWith: []),
        "incline_bb": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["upper chest"], secondary: ["front delts", "triceps"], avoidWith: ["shoulder"]),
        "close_grip_bench_bb": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 2, primary: ["triceps", "chest"], secondary: ["front delts"], avoidWith: ["wrist", "elbow"]),
        "chest_dip": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 2, primary: ["chest", "triceps"], secondary: ["front delts"], avoidWith: ["shoulder"]),
        "incline_press_m": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["upper chest"], secondary: ["front delts", "triceps"], avoidWith: []),
        "arnold_db": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 2, primary: ["shoulders"], secondary: ["triceps"], avoidWith: ["shoulder"]),
        "landmine_press": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 1, primary: ["shoulders", "upper chest"], secondary: ["triceps", "core"], avoidWith: []),
        "shoulder_press_m": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["shoulders"], secondary: ["triceps"], avoidWith: []),
        "pike_pushup": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 1, primary: ["shoulders"], secondary: ["triceps"], avoidWith: ["wrist", "shoulder"]),
        "push_press_bb": .init(since: 2, mechanics: "compound", level: "advanced", unilateral: false, fatigue: 3, primary: ["shoulders"], secondary: ["triceps", "quads"], avoidWith: ["shoulder", "lowerBack"]),
        "chest_supported_row_db": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["upper back", "lats"], secondary: ["rear delts", "biceps"], avoidWith: []),
        "tbar_row": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 3, primary: ["upper back", "lats"], secondary: ["biceps", "rear delts"], avoidWith: ["lowerBack"]),
        "row_m": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["upper back", "lats"], secondary: ["biceps"], avoidWith: []),
        "inverted_row": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["upper back", "lats"], secondary: ["biceps", "core"], avoidWith: []),
        "pendlay_row": .init(since: 2, mechanics: "compound", level: "advanced", unilateral: false, fatigue: 3, primary: ["upper back", "lats"], secondary: ["biceps", "lower back"], avoidWith: ["lowerBack"]),
        "chinup": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 2, primary: ["lats", "biceps"], secondary: ["upper back"], avoidWith: ["elbow"]),
        "pulldown_close": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["lats"], secondary: ["biceps", "upper back"], avoidWith: []),
        "pulldown_single": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 1, primary: ["lats"], secondary: ["biceps"], avoidWith: []),
        "assisted_pullup_m": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["lats"], secondary: ["biceps", "upper back"], avoidWith: []),
        "straight_arm_pulldown": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["lats"], secondary: ["triceps", "core"], avoidWith: []),
        "front_squat_bb": .init(since: 2, mechanics: "compound", level: "advanced", unilateral: false, fatigue: 3, primary: ["quads"], secondary: ["glutes", "core", "upper back"], avoidWith: ["knee", "wrist"]),
        "hack_squat_m": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["quads"], secondary: ["glutes"], avoidWith: ["knee"]),
        "bodyweight_squat": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["quads", "glutes"], secondary: ["core"], avoidWith: ["knee"]),
        "bulgarian_db": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: true, fatigue: 2, primary: ["quads", "glutes"], secondary: ["adductors"], avoidWith: ["knee"]),
        "walking_lunge_db": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 2, primary: ["quads", "glutes"], secondary: ["hamstrings"], avoidWith: ["knee"]),
        "reverse_lunge_bw": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 1, primary: ["quads", "glutes"], secondary: ["hamstrings"], avoidWith: ["knee"]),
        "stepup_db": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 2, primary: ["quads", "glutes"], secondary: [], avoidWith: ["knee"]),
        "trap_bar_deadlift": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 3, primary: ["glutes", "quads", "hamstrings"], secondary: ["upper back", "forearms"], avoidWith: ["lowerBack"]),
        "good_morning_bb": .init(since: 2, mechanics: "compound", level: "advanced", unilateral: false, fatigue: 2, primary: ["hamstrings", "glutes"], secondary: ["lower back"], avoidWith: ["lowerBack"]),
        "sl_rdl_db": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: true, fatigue: 1, primary: ["hamstrings", "glutes"], secondary: ["core"], avoidWith: []),
        "sl_rdl_bw": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: true, fatigue: 1, primary: ["hamstrings", "glutes"], secondary: ["core"], avoidWith: []),
        "back_extension": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["lower back", "glutes"], secondary: ["hamstrings"], avoidWith: []),
        "cable_pullthrough": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["glutes", "hamstrings"], secondary: [], avoidWith: []),
        "hip_thrust_bb": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 2, primary: ["glutes"], secondary: ["hamstrings"], avoidWith: []),
        "glute_bridge_bw": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["glutes"], secondary: ["hamstrings"], avoidWith: []),
        "hip_thrust_m": .init(since: 2, mechanics: "compound", level: "beginner", unilateral: false, fatigue: 1, primary: ["glutes"], secondary: ["hamstrings"], avoidWith: []),
        "leg_curl_lying_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["hamstrings"], secondary: ["calves"], avoidWith: []),
        "leg_curl_seated_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["hamstrings"], secondary: [], avoidWith: []),
        "nordic_curl": .init(since: 2, mechanics: "isolation", level: "advanced", unilateral: false, fatigue: 2, primary: ["hamstrings"], secondary: [], avoidWith: ["knee"]),
        "leg_extension_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["quads"], secondary: [], avoidWith: ["knee"]),
        "fly_db": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["chest"], secondary: ["front delts"], avoidWith: ["shoulder"]),
        "fly_cable": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["chest"], secondary: ["front delts"], avoidWith: []),
        "pec_deck_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["chest"], secondary: [], avoidWith: []),
        "lateral_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["side delts"], secondary: [], avoidWith: []),
        "rear_delt_fly_db": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["rear delts"], secondary: ["upper back"], avoidWith: []),
        "face_pull": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["rear delts", "upper back"], secondary: ["rotator cuff"], avoidWith: []),
        "reverse_pec_deck_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["rear delts"], secondary: ["upper back"], avoidWith: []),
        "curl_bb": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["biceps"], secondary: ["forearms"], avoidWith: ["elbow", "wrist"]),
        "hammer_db": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["biceps", "forearms"], secondary: [], avoidWith: []),
        "incline_curl_db": .init(since: 2, mechanics: "isolation", level: "intermediate", unilateral: false, fatigue: 1, primary: ["biceps"], secondary: [], avoidWith: ["shoulder", "elbow"]),
        "preacher_curl_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["biceps"], secondary: [], avoidWith: ["elbow"]),
        "skullcrusher_bb": .init(since: 2, mechanics: "isolation", level: "intermediate", unilateral: false, fatigue: 1, primary: ["triceps"], secondary: [], avoidWith: ["elbow"]),
        "overhead_ext_db": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["triceps"], secondary: [], avoidWith: ["elbow", "shoulder"]),
        "overhead_ext_cable": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["triceps"], secondary: [], avoidWith: ["elbow"]),
        "diamond_pushup": .init(since: 2, mechanics: "compound", level: "intermediate", unilateral: false, fatigue: 1, primary: ["triceps"], secondary: ["chest"], avoidWith: ["wrist", "elbow"]),
        "calf_db": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: true, fatigue: 1, primary: ["calves"], secondary: [], avoidWith: []),
        "calf_seated_m": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["calves"], secondary: [], avoidWith: []),
        "plank": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["core"], secondary: ["shoulders"], avoidWith: []),
        "dead_bug": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["core"], secondary: [], avoidWith: []),
        "hanging_leg_raise": .init(since: 2, mechanics: "isolation", level: "intermediate", unilateral: false, fatigue: 1, primary: ["core", "hip flexors"], secondary: ["forearms"], avoidWith: ["shoulder"]),
        "cable_crunch": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["core"], secondary: [], avoidWith: []),
        "ab_wheel": .init(since: 2, mechanics: "isolation", level: "advanced", unilateral: false, fatigue: 1, primary: ["core"], secondary: ["lats", "shoulders"], avoidWith: ["lowerBack"]),
        "pallof_press": .init(since: 2, mechanics: "isolation", level: "beginner", unilateral: false, fatigue: 1, primary: ["core"], secondary: ["obliques"], avoidWith: []),
    ]
}

extension ExerciseCues {
    static let all: [String: ExerciseCue] = [
        "bench_bb": .init(setup: "Eyes under the bar, feet planted, shoulder blades pinned back.", cues: ["Grip just outside shoulders", "Lower to mid-chest under control", "Drive up and slightly back"], mistake: "Bouncing the bar off the chest or flaring elbows to 90°."),
        "bench_db": .init(setup: "Sit with dumbbells on thighs, kick them up as you lie back.", cues: ["Wrists stacked over elbows", "Lower to chest level", "Press up and slightly in"], mistake: "Letting the dumbbells drift too wide at the bottom."),
        "incline_db": .init(setup: "Bench at 30°, shoulder blades back and down.", cues: ["Lower to upper chest", "Elbows about 45° from torso", "Press without clanking the bells"], mistake: "Setting the bench too steep so shoulders take over."),
        "chest_press_m": .init(setup: "Seat so handles line up with mid-chest.", cues: ["Back flat against the pad", "Press to near lockout", "Slow return, no slamming"], mistake: "Shrugging the shoulders up as you press."),
        "pushup": .init(setup: "Hands under shoulders, body in one straight line.", cues: ["Brace abs and glutes", "Chest to a fist from the floor", "Push the floor away"], mistake: "Hips sagging or piking up."),
        "ohp_bb": .init(setup: "Bar on front delts, grip just outside shoulders, glutes squeezed.", cues: ["Head back, press straight up", "Head through at the top", "Ribs down, no back arch"], mistake: "Leaning back to turn it into an incline press."),
        "ohp_db": .init(setup: "Seated upright, dumbbells at shoulder height.", cues: ["Palms forward or slightly in", "Press to just short of touching", "Lower to ear level"], mistake: "Arching the lower back off the pad."),
        "row_bb": .init(setup: "Hinge to about 45°, bar hanging at the knees.", cues: ["Brace and keep a flat back", "Pull to the lower ribs", "Pause, then lower under control"], mistake: "Standing up and using momentum on each rep."),
        "row_cable": .init(setup: "Feet on the platform, knees soft, chest tall.", cues: ["Pull handle to the stomach", "Squeeze shoulder blades together", "Let the shoulders reach forward"], mistake: "Rocking the torso back and forth."),
        "row_db": .init(setup: "One hand and knee on the bench, back flat.", cues: ["Pull elbow toward the hip", "Keep shoulders square", "Full stretch at the bottom"], mistake: "Twisting the torso to lift more weight."),
        "pulldown": .init(setup: "Thighs locked under the pad, grip just outside shoulders.", cues: ["Lead with the elbows", "Bar to upper chest", "Control it back up"], mistake: "Leaning far back and turning it into a row."),
        "pullup": .init(setup: "Hang with grip just outside shoulders, ribs down.", cues: ["Pull elbows to your sides", "Chin over the bar", "Lower to a full hang"], mistake: "Kipping or cutting the bottom half short."),
        "squat_bb": .init(setup: "Bar on upper back, feet shoulder width, toes slightly out.", cues: ["Big breath, brace hard", "Knees track over toes", "Drive up through mid-foot"], mistake: "Knees caving in or the chest collapsing forward."),
        "goblet_db": .init(setup: "Hold one dumbbell vertically at the chest.", cues: ["Elbows inside the knees", "Sit down between the hips", "Stand tall, squeeze glutes"], mistake: "Heels lifting off the floor."),
        "leg_press": .init(setup: "Feet mid-platform, shoulder width, back flat on the pad.", cues: ["Lower until hips start to tuck", "Push through the whole foot", "Don't lock the knees hard"], mistake: "Lowering so deep the lower back rounds off the pad."),
        "deadlift_bb": .init(setup: "Bar over mid-foot, shins close, hands just outside legs.", cues: ["Pull the slack out first", "Push the floor away", "Hips and shoulders rise together"], mistake: "Rounding the lower back or jerking the bar."),
        "rdl_bb": .init(setup: "Stand tall with the bar at the hips, soft knees.", cues: ["Push hips back, not down", "Bar slides down the thighs", "Stop at a hamstring stretch"], mistake: "Bending the knees into a squat."),
        "rdl_db": .init(setup: "Dumbbells in front of the thighs, soft knees.", cues: ["Hinge at the hips", "Keep bells close to legs", "Squeeze glutes to stand"], mistake: "Rounding the upper back to reach lower."),
        "split_squat_db": .init(setup: "Long stance, dumbbells at your sides.", cues: ["Drop the back knee straight down", "Front heel stays down", "Drive through the front foot"], mistake: "Stance too short so the front knee jams forward."),
        "curl_db": .init(setup: "Stand tall, palms forward, elbows by your sides.", cues: ["Elbows stay pinned", "Squeeze at the top", "Lower slowly"], mistake: "Swinging the body to lift the weight."),
        "curl_cable": .init(setup: "Low pulley, step back so the cable is under tension.", cues: ["Elbows fixed at your sides", "Curl to shoulder height", "Control the stretch"], mistake: "Letting the elbows drift forward."),
        "pushdown": .init(setup: "High pulley, elbows tucked at your sides.", cues: ["Push down to full lockout", "Upper arms stay still", "Slow on the way up"], mistake: "Leaning over the bar to push with bodyweight."),
        "lateral_db": .init(setup: "Slight forward lean, dumbbells at your sides.", cues: ["Lead with the elbows", "Raise to shoulder height", "Lower over 2–3 seconds"], mistake: "Shrugging the traps or swinging."),
        "lateral_cable": .init(setup: "Low pulley across the body, stand side-on.", cues: ["Raise out to shoulder height", "Slight bend in the elbow", "Keep tension at the bottom"], mistake: "Turning the torso to cheat the weight up."),
        "calf_m": .init(setup: "Balls of the feet on the edge, knees straight.", cues: ["Full stretch at the bottom", "Pause in the stretch", "Rise as high as possible"], mistake: "Bouncing through short half reps."),
        "incline_bb": .init(setup: "Bench at 30°, eyes under the bar, shoulder blades pinned.", cues: ["Lower to the upper chest", "Elbows about 45° from the torso", "Press up and slightly back"], mistake: "Setting the bench so steep it turns into a shoulder press."),
        "close_grip_bench_bb": .init(setup: "Grip about shoulder width, feet planted, shoulder blades back.", cues: ["Elbows tucked close to the body", "Touch the lower chest", "Lock out with the triceps"], mistake: "Gripping so narrow the wrists bend back."),
        "chest_dip": .init(setup: "Support yourself on the bars, arms locked, slight forward lean.", cues: ["Lower until shoulders are just below elbows", "Keep the chest forward", "Press back to lockout"], mistake: "Dropping too deep and straining the front of the shoulder."),
        "incline_press_m": .init(setup: "Seat so the handles line up with the upper chest.", cues: ["Back and head on the pad", "Press to near lockout", "Control the return"], mistake: "Letting the shoulders roll forward off the pad."),
        "arnold_db": .init(setup: "Seated, dumbbells at chin height, palms facing you.", cues: ["Rotate palms forward as you press", "Finish with arms overhead", "Reverse the turn on the way down"], mistake: "Rushing the rotation and losing control at the top."),
        "landmine_press": .init(setup: "Bar end in one hand at the shoulder, staggered stance.", cues: ["Press up and forward along the arc", "Ribs down, glutes tight", "Lower back to the shoulder"], mistake: "Arching back to push the bar further."),
        "shoulder_press_m": .init(setup: "Seat so the handles start at shoulder height.", cues: ["Back flat on the pad", "Press to near lockout", "Lower under control"], mistake: "Lifting the hips off the seat to finish reps."),
        "pike_pushup": .init(setup: "Hips high in an upside-down V, hands shoulder width.", cues: ["Lower the head between the hands", "Elbows track back, not out", "Push the floor away"], mistake: "Letting the hips drop into a normal push-up."),
        "push_press_bb": .init(setup: "Bar on the front delts, feet hip width.", cues: ["Short, quick knee dip", "Drive up through the legs", "Press to lockout, head through"], mistake: "Dipping too deep so it turns into a squat."),
        "chest_supported_row_db": .init(setup: "Chest on an incline bench, dumbbells hanging.", cues: ["Pull elbows back past the torso", "Squeeze shoulder blades together", "Full stretch at the bottom"], mistake: "Lifting the chest off the pad to heave the weight."),
        "tbar_row": .init(setup: "Straddle the bar, hinge to about 45°, flat back.", cues: ["Pull the handle to the chest", "Elbows close to the body", "Lower until arms are straight"], mistake: "Standing up taller on each rep to cheat it up."),
        "row_m": .init(setup: "Chest against the pad, arms reaching forward.", cues: ["Drive the elbows back", "Squeeze for a beat", "Let the shoulders reach forward"], mistake: "Leaning back off the pad."),
        "inverted_row": .init(setup: "Hang under a bar or rings, body in a straight line, heels down.", cues: ["Pull the chest to the bar", "Keep hips up", "Lower to straight arms"], mistake: "Hips sagging so the chest never reaches the bar."),
        "pendlay_row": .init(setup: "Torso near parallel, bar resting on the floor.", cues: ["Pull explosively to the lower chest", "Back stays flat", "Return the bar to the floor each rep"], mistake: "Torso rising with every rep."),
        "chinup": .init(setup: "Hang with palms facing you, shoulder width.", cues: ["Pull the chest toward the bar", "Chin over the bar", "Lower to a full hang"], mistake: "Kicking the legs to get over the bar."),
        "pulldown_close": .init(setup: "V-handle, thighs locked under the pad, chest tall.", cues: ["Pull the handle to the upper chest", "Elbows drive down and back", "Full stretch at the top"], mistake: "Leaning way back and rowing it down."),
        "pulldown_single": .init(setup: "Kneel or sit side-on, one handle overhead.", cues: ["Pull the elbow down to the hip", "Keep the torso still", "Let the lat stretch at the top"], mistake: "Twisting the torso to finish the rep."),
        "assisted_pullup_m": .init(setup: "Knees on the pad, grip just outside shoulders.", cues: ["Pull elbows to your sides", "Chin over the bar", "Lower to straight arms"], mistake: "Choosing so much assistance the reps get no effort."),
        "straight_arm_pulldown": .init(setup: "High pulley, slight hinge, arms nearly straight.", cues: ["Sweep the bar down to the thighs", "Elbows stay soft and fixed", "Slow return overhead"], mistake: "Bending the elbows so it becomes a pushdown."),
        "front_squat_bb": .init(setup: "Bar on the front delts, elbows high, feet shoulder width.", cues: ["Keep the elbows up", "Sit straight down between the hips", "Drive up with a tall chest"], mistake: "Elbows dropping so the bar rolls forward."),
        "hack_squat_m": .init(setup: "Back flat on the pad, feet mid-platform, shoulder width.", cues: ["Lower until thighs pass parallel", "Knees track over toes", "Push through the whole foot"], mistake: "Heels lifting or the lower back peeling off the pad."),
        "bodyweight_squat": .init(setup: "Feet shoulder width, toes slightly out, arms forward.", cues: ["Sit down between the hips", "Knees follow the toes", "Stand tall and squeeze"], mistake: "Heels lifting or the knees caving in."),
        "bulgarian_db": .init(setup: "Rear foot on a bench, front foot far enough forward to sit straight down.", cues: ["Lower the back knee toward the floor", "Front knee tracks over the toes", "Drive up through the front heel"], mistake: "Standing too close so the front heel lifts."),
        "walking_lunge_db": .init(setup: "Dumbbells at your sides, tall posture.", cues: ["Long step, both knees to 90°", "Back knee just above the floor", "Push through the front foot into the next step"], mistake: "Short steps that pile the load onto the front knee."),
        "reverse_lunge_bw": .init(setup: "Stand tall, hands on hips or together.", cues: ["Step back into a lunge", "Back knee toward the floor", "Drive through the front foot to stand"], mistake: "Leaning the torso far forward."),
        "stepup_db": .init(setup: "Box at about knee height, whole foot on the box.", cues: ["Drive through the top foot", "Stand fully tall on the box", "Step down under control"], mistake: "Pushing off the bottom foot to cheat up."),
        "trap_bar_deadlift": .init(setup: "Stand in the middle of the bar, grip the handles, hips back.", cues: ["Chest up, back flat", "Push the floor away", "Stand tall, then lower the same way"], mistake: "Rounding the back to reach the handles."),
        "good_morning_bb": .init(setup: "Bar on the upper back, soft knees, feet hip width.", cues: ["Push the hips straight back", "Keep the back flat", "Stop when hamstrings are stretched"], mistake: "Rounding the lower back to go deeper."),
        "sl_rdl_db": .init(setup: "Dumbbell in the opposite hand to the standing leg.", cues: ["Hinge while the back leg reaches behind", "Hips stay square to the floor", "Stand by squeezing the glute"], mistake: "Opening the hip so the torso twists."),
        "sl_rdl_bw": .init(setup: "Stand on one leg, soft knee, arms reaching forward.", cues: ["Hinge as the back leg reaches behind", "Keep the back flat", "Squeeze the glute to stand"], mistake: "Bending the standing knee into a squat."),
        "back_extension": .init(setup: "Hips on the pad edge, ankles locked, arms crossed.", cues: ["Hinge down with a flat back", "Rise until body is straight", "Squeeze the glutes at the top"], mistake: "Swinging up and over-arching at the top."),
        "cable_pullthrough": .init(setup: "Face away from a low pulley, rope between the legs.", cues: ["Push the hips back", "Snap the hips forward to stand", "Squeeze the glutes at lockout"], mistake: "Squatting down instead of hinging."),
        "hip_thrust_bb": .init(setup: "Upper back on a bench, bar padded over the hips, feet flat.", cues: ["Drive through the heels", "Hips up until the body is flat", "Chin tucked, ribs down"], mistake: "Arching the lower back instead of extending the hips."),
        "glute_bridge_bw": .init(setup: "Lie on your back, knees bent, feet flat near the hips.", cues: ["Press through the heels", "Lift hips to a straight line", "Pause and squeeze at the top"], mistake: "Pushing through the toes and feeling it in the lower back."),
        "hip_thrust_m": .init(setup: "Pad across the hips, upper back on the support.", cues: ["Drive the hips up", "Pause at full extension", "Lower under control"], mistake: "Overarching the back at the top."),
        "leg_curl_lying_m": .init(setup: "Knees just off the bench edge, pad above the heels.", cues: ["Hips pressed into the bench", "Curl the heels toward the glutes", "Lower slowly"], mistake: "Hips lifting off the bench."),
        "leg_curl_seated_m": .init(setup: "Knees lined up with the pivot, thigh pad snug.", cues: ["Curl the heels under", "Pause at full bend", "Control the return"], mistake: "Letting the weight stack slam at the top."),
        "nordic_curl": .init(setup: "Kneel with the ankles anchored, body straight.", cues: ["Lower forward as slowly as you can", "Keep the hips extended", "Catch yourself, push back up"], mistake: "Bending at the hips to shorten the lever."),
        "leg_extension_m": .init(setup: "Knees lined up with the pivot, pad above the ankles.", cues: ["Extend to full lockout", "Squeeze the quads", "Lower over 2–3 seconds"], mistake: "Kicking the weight up with momentum."),
        "fly_db": .init(setup: "Lie on a flat bench, dumbbells over the chest, slight elbow bend.", cues: ["Open wide in an arc", "Stop at a comfortable stretch", "Hug the weights back up"], mistake: "Bending the elbows so it turns into a press."),
        "fly_cable": .init(setup: "Pulleys at shoulder height, staggered stance, slight lean.", cues: ["Sweep the hands together", "Elbows stay softly bent", "Slow return to a stretch"], mistake: "Shrugging the shoulders up during the fly."),
        "pec_deck_m": .init(setup: "Seat so the handles are at chest height.", cues: ["Bring the handles together", "Squeeze for a beat", "Open under control"], mistake: "Letting the weight pull the arms too far back."),
        "lateral_m": .init(setup: "Pivot lined up with the shoulders, pads on the outer arms.", cues: ["Lead with the elbows", "Raise to shoulder height", "Lower slowly"], mistake: "Shrugging the traps to lift the pads."),
        "rear_delt_fly_db": .init(setup: "Hinge forward with a flat back, dumbbells hanging.", cues: ["Raise out to the sides", "Lead with the elbows", "Lower with control"], mistake: "Swinging the torso up to move the weight."),
        "face_pull": .init(setup: "Rope at face height, thumbs toward you.", cues: ["Pull the rope toward the eyes", "Elbows high and wide", "Rotate the hands back at the end"], mistake: "Pulling to the chest so it becomes a row."),
        "reverse_pec_deck_m": .init(setup: "Face the pad, handles at shoulder height.", cues: ["Sweep the arms back", "Keep a slight elbow bend", "Return slowly"], mistake: "Pinching the shoulder blades instead of moving the arms."),
        "curl_bb": .init(setup: "Stand tall, shoulder-width grip, elbows at your sides.", cues: ["Curl without moving the elbows", "Squeeze at the top", "Lower all the way"], mistake: "Swinging the hips to start each rep."),
        "hammer_db": .init(setup: "Dumbbells at your sides, palms facing in.", cues: ["Curl with thumbs up", "Elbows stay pinned", "Lower under control"], mistake: "Letting the elbows drift forward."),
        "incline_curl_db": .init(setup: "Bench at 45°, arms hanging straight down.", cues: ["Curl without moving the upper arm", "Turn the palms up", "Full stretch at the bottom"], mistake: "Lifting the shoulders off the bench."),
        "preacher_curl_m": .init(setup: "Armpits snug to the pad, arms flat.", cues: ["Curl to full bend", "Pause and squeeze", "Lower to nearly straight"], mistake: "Letting the weight drop fast at the bottom."),
        "skullcrusher_bb": .init(setup: "Lie on a bench, bar above the forehead, arms angled slightly back.", cues: ["Bend only at the elbows", "Lower toward the forehead", "Extend to lockout"], mistake: "Elbows flaring wide."),
        "overhead_ext_db": .init(setup: "Hold one dumbbell overhead with both hands, ribs down.", cues: ["Lower behind the head", "Elbows point forward", "Extend to lockout"], mistake: "Arching the lower back as the weight goes down."),
        "overhead_ext_cable": .init(setup: "Face away from a low or mid pulley, rope behind the head.", cues: ["Extend forward and up", "Upper arms stay still", "Slow return to a stretch"], mistake: "Moving the shoulders instead of the elbows."),
        "diamond_pushup": .init(setup: "Hands close together under the chest, body straight.", cues: ["Elbows track back", "Chest to the hands", "Press to full lockout"], mistake: "Hips sagging toward the floor."),
        "calf_db": .init(setup: "Ball of the foot on a step, dumbbell in one hand, other hand on support.", cues: ["Drop to a full stretch", "Rise as high as possible", "Pause at the top"], mistake: "Bouncing through short reps."),
        "calf_seated_m": .init(setup: "Pad on the lower thighs, balls of the feet on the plate.", cues: ["Full stretch at the bottom", "Press up as high as possible", "Pause, then lower slowly"], mistake: "Using tiny half reps."),
        "plank": .init(setup: "Forearms under shoulders, body in one straight line.", cues: ["Squeeze glutes and abs", "Ribs down, neck long", "Breathe steadily"], mistake: "Hips sagging or piking up."),
        "dead_bug": .init(setup: "On your back, arms up, knees bent at 90° over the hips.", cues: ["Press the lower back into the floor", "Extend opposite arm and leg slowly", "Return and switch sides"], mistake: "Lower back lifting off the floor."),
        "hanging_leg_raise": .init(setup: "Hang from a bar, shoulders engaged, legs together.", cues: ["Curl the pelvis up", "Raise the legs without swinging", "Lower slowly"], mistake: "Swinging the legs with momentum."),
        "cable_crunch": .init(setup: "Kneel facing a high pulley, rope beside the head.", cues: ["Curl the ribs toward the hips", "Hips stay still", "Slow return to a stretch"], mistake: "Sitting back on the heels to pull with the hips."),
        "ab_wheel": .init(setup: "Kneel with the wheel under the shoulders.", cues: ["Brace hard, roll forward slowly", "Stop before the back arches", "Pull back with the abs"], mistake: "Lower back sagging at the far point."),
        "pallof_press": .init(setup: "Stand side-on to a chest-height pulley, handle at the chest.", cues: ["Press the handle straight out", "Resist the twist", "Bring it back to the chest"], mistake: "Letting the torso rotate toward the pulley."),
    ]
}
