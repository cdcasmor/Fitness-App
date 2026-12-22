import Foundation
import SwiftData

/// One planned set inside a `PlannedExercise` (persisted in order 0..<sets).
struct PlannedSet: Codable, Hashable, Sendable {
    var setIndex: Int
    var targetReps: Int
    var targetLoadKg: Double
    var targetRpe: Double
}

/// Persisted 6-week training program (weeks -> days -> exercises -> planned sets).
@Model
final class TrainingProgram {
    var id: UUID = UUID()
    var name: String = "MONOLITH 6-WEEK BLOCK"
    var goalRaw: String = Goal.hypertrophy.rawValue
    var daysPerWeek: Int = 4
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    /// program.design 3.0.0+: the AI's split type and its "why this fits you" sentences. Empty for older
    /// programs, imports and the starter template; the overview then infers the split and explains it from answers.
    var splitType: String?
    var periodizationRaw: String?
    var whyItFits: [String] = []
    @Relationship(deleteRule: .cascade, inverse: \ProgramWeek.program)
    var weeks: [ProgramWeek] = []

    init(name: String = "MONOLITH 6-WEEK BLOCK", goal: Goal = .hypertrophy, daysPerWeek: Int = 4) {
        self.name = name
        self.goalRaw = goal.rawValue
        self.daysPerWeek = daysPerWeek
    }

    var sortedWeeks: [ProgramWeek] { weeks.sorted { $0.weekNumber < $1.weekNumber } }
}

/// One week (1...6) inside a `TrainingProgram`. Week 6 is always deload.
@Model
final class ProgramWeek {
    var weekNumber: Int = 1
    var isDeload: Bool = false
    var program: TrainingProgram?
    @Relationship(deleteRule: .cascade, inverse: \ProgramDay.week)
    var days: [ProgramDay] = []

    init(weekNumber: Int, isDeload: Bool = false) {
        self.weekNumber = weekNumber
        self.isDeload = isDeload
    }

    var sortedDays: [ProgramDay] { days.sorted { $0.sessionIndex < $1.sessionIndex } }
}

/// One training day inside a `ProgramWeek` (e.g. UPPER A, LOWER A).
@Model
final class ProgramDay {
    var sessionIndex: Int = 0
    var label: String = ""
    var week: ProgramWeek?
    @Relationship(deleteRule: .cascade, inverse: \PlannedExercise.day)
    var exercises: [PlannedExercise] = []

    init(sessionIndex: Int, label: String) {
        self.sessionIndex = sessionIndex
        self.label = label
    }

    var sortedExercises: [PlannedExercise] { exercises.sorted { $0.order < $1.order } }
}

/// Queued NSOD progression call persisted when a workout finishes offline; retried on launch.
@Model
final class PendingNsodSync {
    var id: UUID = UUID()
    var createdAt: Date = Date.now
    var targetWeek: Int = 2
    var sessionIndex: Int = 0
    var experience: String = Experience.intermediate.rawValue
    var weekInMeso: Int = 2
    var isDeloadWeek: Bool = false
    var prevTooHard: Bool = false
    var items: [NsodClient.Last] = []
    var exerciseOrders: [Int] = []
    var checkInSets: [Int] = []
    var prevTooHardNext: [Bool] = []
    var jointPainExerciseId: String?
    var attempts: Int = 0

    init(targetWeek: Int, sessionIndex: Int, context: NsodClient.Context, items: [NsodClient.Last],
         exerciseOrders: [Int], checkInSets: [Int], prevTooHardNext: [Bool], jointPainExerciseId: String?) {
        self.targetWeek = targetWeek
        self.sessionIndex = sessionIndex
        self.experience = context.experience
        self.weekInMeso = context.weekInMeso
        self.isDeloadWeek = context.isDeloadWeek
        self.prevTooHard = context.prevTooHard
        self.items = items
        self.exerciseOrders = exerciseOrders
        self.checkInSets = checkInSets
        self.prevTooHardNext = prevTooHardNext
        self.jointPainExerciseId = jointPainExerciseId
    }

    var nsodContext: NsodClient.Context {
        NsodClient.Context(experience: experience, weekInMeso: weekInMeso,
                           isDeloadWeek: isDeloadWeek, prevTooHard: prevTooHard)
    }
}
