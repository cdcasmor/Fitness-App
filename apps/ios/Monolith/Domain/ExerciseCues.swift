import Foundation

/// Coaching content per exercise (F-19 stills + cues; demos come later, D-28).
struct ExerciseCue: Sendable {
    let setup: String
    let cues: [String]
    let mistake: String
}

enum ExerciseCues {
    static func cue(_ id: String) -> ExerciseCue? { all[id] }

    // `all` is generated from packages/exercises/src/library.json (ExerciseLibrary.generated.swift).
}
