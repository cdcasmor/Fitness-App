import CryptoKit
import Foundation

/// D-53 cloud backup payloads: plain Codable copies of local models, one per `backup_items` row.
enum BackupCodec {
    enum Kind: String, Codable, CaseIterable, Sendable {
        case workout, food, program, bodycomp, settings
    }

    struct Workout: Codable, Equatable, Sendable {
        var clientId: String
        var sessionLabel: String
        var weekNumber: Int
        var sessionIndex: Int
        var startedAt: Date
        var endedAt: Date
        var updatedAt: Date
        var sets: [LoggedSet]
        var soreness: String?
        var difficulty: String?
        var pump: String?
        var jointPainExerciseId: String?
    }

    struct Food: Codable, Equatable, Sendable {
        var name: String
        var kcal: Int
        var proteinG: Double
        var carbsG: Double
        var fatG: Double
        var waterMl: Int
        var loggedAt: Date
        /// Meal breakdown (optional so older backups still decode).
        var itemsJSON: String?
    }

    struct ExerciseSlot: Codable, Equatable, Sendable {
        var order: Int, block: Int, exerciseId: String, sets: Int
        var repMin: Int, repMax: Int, repsTarget: Int
        var loadKg: Double, rpeTarget: Double, prevTooHard: Bool, reason: String
        var plannedSets: [PlannedSet]
    }

    struct Day: Codable, Equatable, Sendable {
        var sessionIndex: Int, label: String, exercises: [ExerciseSlot]
    }

    struct Week: Codable, Equatable, Sendable {
        var weekNumber: Int, isDeload: Bool, days: [Day]
    }

    struct Program: Codable, Equatable, Sendable {
        var name: String, goalRaw: String, daysPerWeek: Int, createdAt: Date
        /// Newest edit anywhere in the program; decides which copy wins.
        var stamp: Date
        var weeks: [Week]
        /// program.design 3.0.0+; absent in older backups.
        var splitType: String? = nil
        var periodizationRaw: String? = nil
        var whyItFits: [String]? = nil
    }

    struct Settings: Codable, Equatable, Sendable {
        var bodyGoalRaw: String, weeklyRatePctBw: Double, activityJobRaw: String
        var dailySteps: Int, sessionLengthMin: Int, customGoalText: String
        var secondPlanRaw: String, secondPlanDaysPerWeek: Int, secondPlanStartedAt: Date?
        var kcalTarget: Int, proteinTargetG: Int, carbsTargetG: Int, fatTargetG: Int
        var favoriteFoodIds: [String]
    }

    // MARK: Model -> payload

    static func workout(_ log: WorkoutLog) -> Workout {
        Workout(clientId: log.clientId.uuidString.lowercased(), sessionLabel: log.sessionLabel,
                weekNumber: log.weekNumber, sessionIndex: log.sessionIndex, startedAt: log.startedAt,
                endedAt: log.endedAt, updatedAt: log.updatedAt, sets: log.sets, soreness: log.sorenessRaw,
                difficulty: log.difficultyRaw, pump: log.pumpRaw, jointPainExerciseId: log.jointPainExerciseId)
    }

    static func food(_ entry: FoodEntry) -> Food {
        Food(name: entry.name, kcal: entry.kcal, proteinG: entry.proteinG, carbsG: entry.carbsG,
             fatG: entry.fatG, waterMl: entry.waterMl, loggedAt: entry.loggedAt,
             itemsJSON: entry.itemsJSON.isEmpty ? nil : entry.itemsJSON)
    }

    /// Food entries have no id of their own; time + name is stable and unique in practice.
    static func foodId(_ food: Food) -> String {
        let ms = Int64((food.loggedAt.timeIntervalSince1970 * 1000).rounded())
        return "\(ms)-" + digest(Data(food.name.utf8)).prefix(12)
    }

    static func program(_ program: TrainingProgram) -> Program {
        var stamp = program.updatedAt
        let weeks = program.sortedWeeks.map { week in
            Week(weekNumber: week.weekNumber, isDeload: week.isDeload, days: week.sortedDays.map { day in
                Day(sessionIndex: day.sessionIndex, label: day.label, exercises: day.sortedExercises.map { ex in
                    stamp = max(stamp, ex.updatedAt)
                    return ExerciseSlot(order: ex.order, block: ex.block, exerciseId: ex.exerciseId, sets: ex.sets,
                                    repMin: ex.repMin, repMax: ex.repMax, repsTarget: ex.repsTarget,
                                    loadKg: ex.loadKg, rpeTarget: ex.rpeTarget, prevTooHard: ex.prevTooHard,
                                    reason: ex.reason, plannedSets: ex.plannedSets)
                })
            })
        }
        return Program(name: program.name, goalRaw: program.goalRaw, daysPerWeek: program.daysPerWeek,
                       createdAt: program.createdAt, stamp: stamp, weeks: weeks, splitType: program.splitType,
                       periodizationRaw: program.periodizationRaw,
                       whyItFits: program.whyItFits.isEmpty ? nil : program.whyItFits)
    }

    static func settings(_ p: Profile) -> Settings {
        Settings(bodyGoalRaw: p.bodyGoalRaw, weeklyRatePctBw: p.weeklyRatePctBw, activityJobRaw: p.activityJobRaw,
                 dailySteps: p.dailySteps, sessionLengthMin: p.sessionLengthMin, customGoalText: p.customGoalText,
                 secondPlanRaw: p.secondPlanRaw, secondPlanDaysPerWeek: p.secondPlanDaysPerWeek,
                 secondPlanStartedAt: p.secondPlanStartedAt, kcalTarget: p.kcalTarget,
                 proteinTargetG: p.proteinTargetG, carbsTargetG: p.carbsTargetG, fatTargetG: p.fatTargetG,
                 favoriteFoodIds: p.favoriteFoodIds)
    }

    // MARK: Payload -> model

    static func makeLog(_ w: Workout) -> WorkoutLog {
        let log = WorkoutLog(sessionLabel: w.sessionLabel, weekNumber: w.weekNumber, sessionIndex: w.sessionIndex,
                             startedAt: w.startedAt, endedAt: w.endedAt, sets: w.sets)
        log.clientId = UUID(uuidString: w.clientId) ?? UUID()
        log.updatedAt = w.updatedAt
        log.sorenessRaw = w.soreness
        log.difficultyRaw = w.difficulty
        log.pumpRaw = w.pump
        log.jointPainExerciseId = w.jointPainExerciseId
        return log
    }

    static func makeFood(_ f: Food) -> FoodEntry {
        let entry = FoodEntry(name: f.name, kcal: f.kcal, proteinG: f.proteinG, carbsG: f.carbsG,
                              fatG: f.fatG, at: f.loggedAt)
        entry.waterMl = f.waterMl
        entry.itemsJSON = f.itemsJSON ?? ""
        return entry
    }

    static func makeProgram(_ p: Program) -> TrainingProgram {
        let program = TrainingProgram(name: p.name, goal: Goal(rawValue: p.goalRaw) ?? .hypertrophy,
                                      daysPerWeek: p.daysPerWeek)
        program.createdAt = p.createdAt
        program.updatedAt = p.stamp
        program.splitType = p.splitType
        program.periodizationRaw = p.periodizationRaw
        program.whyItFits = p.whyItFits ?? []
        program.weeks = p.weeks.map { w in
            let week = ProgramWeek(weekNumber: w.weekNumber, isDeload: w.isDeload)
            week.days = w.days.map { d in
                let day = ProgramDay(sessionIndex: d.sessionIndex, label: d.label)
                day.exercises = d.exercises.map { e in
                    let ex = PlannedExercise(weekNumber: w.weekNumber, sessionIndex: d.sessionIndex, order: e.order,
                                             block: e.block, exerciseId: e.exerciseId, sets: e.sets,
                                             repMin: e.repMin, repMax: e.repMax, rpeTarget: e.rpeTarget)
                    ex.repsTarget = e.repsTarget
                    ex.loadKg = e.loadKg
                    ex.prevTooHard = e.prevTooHard
                    ex.reason = e.reason
                    ex.plannedSets = e.plannedSets
                    ex.updatedAt = p.stamp
                    return ex
                }
                return day
            }
            return week
        }
        return program
    }

    static func apply(_ s: Settings, to p: Profile) {
        p.bodyGoalRaw = s.bodyGoalRaw; p.weeklyRatePctBw = s.weeklyRatePctBw; p.activityJobRaw = s.activityJobRaw
        p.dailySteps = s.dailySteps; p.sessionLengthMin = s.sessionLengthMin; p.customGoalText = s.customGoalText
        p.secondPlanRaw = s.secondPlanRaw; p.secondPlanDaysPerWeek = s.secondPlanDaysPerWeek
        p.secondPlanStartedAt = s.secondPlanStartedAt; p.kcalTarget = s.kcalTarget
        p.proteinTargetG = s.proteinTargetG; p.carbsTargetG = s.carbsTargetG; p.fatTargetG = s.fatTargetG
        p.favoriteFoodIds = s.favoriteFoodIds
    }

    static func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
