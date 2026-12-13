import Foundation
import SwiftData

enum Experience: String, Codable, CaseIterable, Sendable {
    case beginner, intermediate, advanced
    var label: String {
        switch self {
        case .beginner: "BEGINNER · 0–1 YRS"
        case .intermediate: "INTERMEDIATE · 1–3 YRS"
        case .advanced: "ADVANCED · 3+ YRS"
        }
    }
}

enum Units: String, Codable, CaseIterable, Sendable { case metric, imperial }

/// Local profile (mirrors `profiles`, docs/04). Prototype: on-device only.
@Model
final class Profile {
    var experienceRaw: String
    var daysPerWeek: Int
    var timezoneId: String
    var unitsRaw: String
    var equipmentRaw: [String]
    var completedSessions: Int
    var createdAt: Date

    init(experience: Experience, daysPerWeek: Int, timezoneId: String, units: Units, equipment: [Equipment]) {
        experienceRaw = experience.rawValue
        self.daysPerWeek = daysPerWeek
        self.timezoneId = timezoneId
        unitsRaw = units.rawValue
        equipmentRaw = equipment.map(\.rawValue)
        completedSessions = 0
        createdAt = .now
    }

    var experience: Experience { Experience(rawValue: experienceRaw) ?? .intermediate }
    var ownedEquipment: Set<Equipment> { Set(equipmentRaw.compactMap(Equipment.init(rawValue:))) }
    var week: Int { Mesocycle.week(completedSessions: completedSessions, daysPerWeek: daysPerWeek) }
}

/// One exercise slot in the program with its current NSOD target (mirrors `prescriptions`).
@Model
final class PlannedExercise {
    var sessionIndex: Int
    var order: Int
    var block: Int
    var exerciseId: String
    var sets: Int
    var repMin: Int
    var repMax: Int
    var repsTarget: Int
    var loadKg: Double
    var rpeTarget: Double
    var prevTooHard: Bool
    var reason: String

    init(sessionIndex: Int, order: Int, block: Int, exerciseId: String, sets: Int,
         repMin: Int, repMax: Int, rpeTarget: Double) {
        self.sessionIndex = sessionIndex
        self.order = order
        self.block = block
        self.exerciseId = exerciseId
        self.sets = sets
        self.repMin = repMin
        self.repMax = repMax
        repsTarget = repMin
        loadKg = 0
        self.rpeTarget = rpeTarget
        prevTooHard = false
        reason = "Enter your working weight on the first session."
    }

    var exercise: Exercise? { ExerciseCatalog.exercise(exerciseId) }
}

struct LoggedSet: Codable, Hashable, Sendable {
    var exerciseId: String
    var setIndex: Int
    var loadKg: Double
    var reps: Int
    var rpe: Double
}

/// A finished workout (mirrors `workout_logs` + `set_logs`).
@Model
final class WorkoutLog {
    var sessionLabel: String
    var startedAt: Date
    var endedAt: Date
    var sets: [LoggedSet]
    var sorenessRaw: String?
    var difficultyRaw: String?
    var pumpRaw: String?
    var jointPainExerciseId: String?

    init(sessionLabel: String, startedAt: Date, endedAt: Date, sets: [LoggedSet]) {
        self.sessionLabel = sessionLabel
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.sets = sets
    }
}
