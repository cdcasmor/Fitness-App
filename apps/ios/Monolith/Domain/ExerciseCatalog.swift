import Foundation

enum Equipment: String, Codable, CaseIterable, Sendable {
    case barbell, dumbbell, machine, cable, bodyweight

    /// Rounding increment in kg (docs/05 §2 rule 5).
    var incrementKg: Double {
        switch self {
        case .barbell: 2.5
        case .dumbbell: 2
        case .machine, .cable: 5
        case .bodyweight: 0
        }
    }

    var label: String { rawValue.uppercased() }
}

enum Pattern: String, Codable, Sendable {
    case horizontalPush, verticalPush, horizontalPull, verticalPull
    case squat, hinge, lunge, elbowFlexion, elbowExtension, lateralRaise, calf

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
        }
    }
}

struct Exercise: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let pattern: Pattern
    let equipment: Equipment
}

/// Global exercise catalogue (prototype subset of the `exercises` table).
enum ExerciseCatalog {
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
    ]

    static func exercise(_ id: String) -> Exercise? { all.first { $0.id == id } }
}
