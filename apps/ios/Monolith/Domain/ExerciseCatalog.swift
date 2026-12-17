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

struct Exercise: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let pattern: Pattern
    let equipment: Equipment
}

/// Global exercise catalogue. `all`, `info` and `version` are generated from packages/exercises (D-61).
enum ExerciseCatalog {
    static func exercise(_ id: String) -> Exercise? { all.first { $0.id == id } }
}
