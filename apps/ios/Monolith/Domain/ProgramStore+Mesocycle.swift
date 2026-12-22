import Foundation
import SwiftData

/// Writes the mesocycle's planned RPE (D-73) into stored plan rows. NSOD keeps owning loads, reps and sets.
@MainActor
extension ProgramStore {
    /// Every row of `program` from `fromWeek` on gets its week's planned RPE.
    static func applyMesocycle(to program: TrainingProgram, experience: Experience, fromWeek: Int = 1) {
        for week in program.weeks where week.weekNumber >= fromWeek {
            for day in week.days {
                for row in day.exercises {
                    let rpe = Mesocycle.rpe(week: week.weekNumber, repMax: row.repMax, experience: experience,
                                            goal: Goal(rawValue: program.goalRaw) ?? .hypertrophy)
                    if row.rpeTarget != rpe {
                        row.rpeTarget = rpe
                        row.syncPlannedSets()
                    }
                }
            }
        }
    }

    /// Launch: bring the current program's later weeks onto the mesocycle. The week in progress is left alone,
    /// so a lifter mid-week doesn't see targets change between sessions.
    static func applyMesocycle(in context: ModelContext, profile: Profile) {
        guard let program = (try? context.fetch(FetchDescriptor<TrainingProgram>()))?.first else { return }
        applyMesocycle(to: program, experience: profile.experience, fromWeek: profile.week + 1)
        try? context.save()
    }
}
