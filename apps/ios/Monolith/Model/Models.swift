import Foundation
import SwiftData

/// Local profile (mirrors `profiles`, docs/04).
/// Every property has a default so SwiftData can migrate older installs.
@Model
final class Profile {
    var displayName: String = ""
    var email: String = ""
    var avatarURL: String = ""
    var dob: Date = Date(timeIntervalSince1970: 631_152_000)
    var sexRaw: String = Sex.unspecified.rawValue
    var heightCm: Double = 0
    var weightKg: Double = 0
    var goalRaw: String = Goal.hypertrophy.rawValue
    var bodyGoalRaw: String = BodyGoal.maintain.rawValue
    var weeklyRatePctBw: Double = 0.0
    var activityJobRaw: String = JobActivity.desk.rawValue
    var dailySteps: Int = 7500
    var sessionLengthMin: Int = 60
    var experienceRaw: String = Experience.intermediate.rawValue
    var daysPerWeek: Int = 4
    var weeklyMileageKm: Double = 0
    var limitations: String = ""
    var customGoalText: String = ""
    /// R4-2b: parallel second plan (Premium). Empty = none.
    var secondPlanRaw: String = ""
    var secondPlanDaysPerWeek: Int = 2
    var secondPlanStartedAt: Date?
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
    var bodyGoal: BodyGoal {
        get { BodyGoal(rawValue: bodyGoalRaw) ?? .maintain }
        set { bodyGoalRaw = newValue.rawValue }
    }
    var activityJob: JobActivity {
        get { JobActivity(rawValue: activityJobRaw) ?? .desk }
        set { activityJobRaw = newValue.rawValue }
    }
    var sex: Sex {
        get { Sex(rawValue: sexRaw) ?? .unspecified }
        set { sexRaw = newValue.rawValue }
    }
    var units: Units {
        get { Units(rawValue: unitsRaw) ?? .metric }
        set { unitsRaw = newValue.rawValue }
    }
    var ageYears: Int {
        max(18, Calendar.current.dateComponents([.year], from: dob, to: .now).year ?? 25)
    }
    var ownedEquipment: Set<Equipment> { Set(equipmentRaw.compactMap(Equipment.init(rawValue:))) }
    /// Week of the 6-week block, on real days (D-77); position-based only until the schedule exists.
    var week: Int {
        ScheduleStore.shared.week(for: self)?.week ?? Mesocycle.week(completedSessions: completedSessions, daysPerWeek: daysPerWeek)
    }
    /// The week the next workout belongs to: next week once this one is complete.
    var trainingWeek: Int { ScheduleStore.shared.week(for: self)?.weekForNextSession ?? week }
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
        // Baseline/uncalibrated sets start at the rep-range midpoint (e.g. 6–10 → 8, 3–6 → 5) rather than repMin (Feedback #15).
        repsTarget = (repMin + repMax + 1) / 2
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
    /// Water logged with this entry (water-only entries have kcal 0 and name "Water").
    var waterMl: Int = 0
    /// What the meal was made of (AI estimate or edited), as JSON `[FoodItemLine]`. Empty = totals only.
    var itemsJSON: String = ""

    init(name: String, kcal: Int, proteinG: Double, carbsG: Double, fatG: Double, at: Date = .now) {
        self.name = name
        self.kcal = kcal
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        loggedAt = at
    }
}
