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

enum Sex: String, Codable, CaseIterable, Sendable { case male, female, unspecified }

enum Goal: String, Codable, CaseIterable, Sendable {
    case strength, hypertrophy, hybrid, performance
    var label: String {
        switch self {
        case .strength: "BUILDING STRENGTH"
        case .hypertrophy: "HYPERTROPHY"
        case .hybrid: "HYBRID TRAINING"
        case .performance: "ATHLETIC PERFORMANCE"
        }
    }
    var blurb: String {
        switch self {
        case .strength: "Heavy compound focus, lower reps."
        case .hypertrophy: "Muscle growth, moderate reps and volume."
        case .hybrid: "Lifting plus running or conditioning."
        case .performance: "Power, speed and athletic carryover."
        }
    }
}

/// Local profile (mirrors `profiles`, docs/04). On-device until accounts (M7).
/// Every property has a default so SwiftData can migrate older installs.
@Model
final class Profile {
    var displayName: String = ""
    var dob: Date = Date(timeIntervalSince1970: 631_152_000)
    var sexRaw: String = Sex.unspecified.rawValue
    var heightCm: Double = 0
    var weightKg: Double = 0
    var goalRaw: String = Goal.hypertrophy.rawValue
    var experienceRaw: String = Experience.intermediate.rawValue
    var daysPerWeek: Int = 4
    var weeklyMileageKm: Double = 0
    var limitations: String = ""
    var timezoneId: String = TimeZone.current.identifier
    var unitsRaw: String = Units.metric.rawValue
    var equipmentRaw: [String] = Equipment.allCases.map(\.rawValue)
    var completedSessions: Int = 0
    var checkinsMandatory: Bool = false
    var sorenessCheck: Bool = true
    var kcalTarget: Int = 0
    var proteinTargetG: Int = 0
    var carbsTargetG: Int = 0
    var fatTargetG: Int = 0
    var favoriteFoodIds: [String] = []
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now

    init(experience: Experience, daysPerWeek: Int, timezoneId: String, units: Units, equipment: [Equipment]) {
        experienceRaw = experience.rawValue
        self.daysPerWeek = daysPerWeek
        self.timezoneId = timezoneId
        unitsRaw = units.rawValue
        equipmentRaw = equipment.map(\.rawValue)
    }

    var experience: Experience {
        get { Experience(rawValue: experienceRaw) ?? .intermediate }
        set { experienceRaw = newValue.rawValue }
    }
    var goal: Goal {
        get { Goal(rawValue: goalRaw) ?? .hypertrophy }
        set { goalRaw = newValue.rawValue }
    }
    var sex: Sex {
        get { Sex(rawValue: sexRaw) ?? .unspecified }
        set { sexRaw = newValue.rawValue }
    }
    var units: Units {
        get { Units(rawValue: unitsRaw) ?? .metric }
        set { unitsRaw = newValue.rawValue }
    }
    var ownedEquipment: Set<Equipment> { Set(equipmentRaw.compactMap(Equipment.init(rawValue:))) }
    var week: Int { Mesocycle.week(completedSessions: completedSessions, daysPerWeek: daysPerWeek) }
    var timeZone: TimeZone { TimeZone(identifier: timezoneId) ?? .current }
}

/// One exercise slot in the program with its current NSOD target (mirrors `prescriptions`).
@Model
final class PlannedExercise {
    var weekNumber: Int = 1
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
    var plannedSets: [PlannedSet] = []
    var updatedAt: Date = Date.now
    var day: ProgramDay?

    init(weekNumber: Int = 1, sessionIndex: Int, order: Int, block: Int, exerciseId: String, sets: Int,
         repMin: Int, repMax: Int, rpeTarget: Double) {
        self.weekNumber = weekNumber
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
        reason = weekNumber == 6 ? "Deload week: -15% load after week 5."
            : "Enter your working weight on the first session."
        syncPlannedSets()
    }

    func syncPlannedSets() {
        plannedSets = (0..<max(0, sets)).map { idx in
            PlannedSet(setIndex: idx, targetReps: repsTarget, targetLoadKg: loadKg, targetRpe: rpeTarget)
        }
        updatedAt = .now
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
    var clientId: UUID = UUID()
    var sessionLabel: String
    var weekNumber: Int = 1
    var sessionIndex: Int = 0
    var startedAt: Date
    var endedAt: Date
    var updatedAt: Date = Date.now
    var sets: [LoggedSet]
    var sorenessRaw: String?
    var difficultyRaw: String?
    var pumpRaw: String?
    var jointPainExerciseId: String?

    init(sessionLabel: String, weekNumber: Int = 1, sessionIndex: Int = 0,
         startedAt: Date, endedAt: Date, sets: [LoggedSet]) {
        self.sessionLabel = sessionLabel
        self.weekNumber = weekNumber
        self.sessionIndex = sessionIndex
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.sets = sets
    }
}

/// A user-confirmed food entry (mirrors `food_logs`, source = manual for now).
@Model
final class FoodEntry {
    var loggedAt: Date = Date.now
    var name: String = ""
    var kcal: Int = 0
    var proteinG: Double = 0
    var carbsG: Double = 0
    var fatG: Double = 0

    init(name: String, kcal: Int, proteinG: Double, carbsG: Double, fatG: Double, at: Date = .now) {
        self.name = name
        self.kcal = kcal
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        loggedAt = at
    }
}
