import Foundation
import SwiftData

/// Applies an accepted D-56 suggestion to the program. Limits: ±1 set (2–5 sets), −10%/+2.5% load,
/// the coming week only (swap: rest of the block). Returns a one-line summary of what changed.
@MainActor
enum CoachingApply {
    @discardableResult
    static func apply(_ action: CoachingRules.Action, profile: Profile, program: TrainingProgram,
                      in context: ModelContext) -> String {
        let nextWeek = ProgramStore.nextWeek(after: profile.week)
        func rows(week: Int) -> [PlannedExercise] {
            program.sortedWeeks.first { $0.weekNumber == week }?.sortedDays.flatMap(\.sortedExercises) ?? []
        }
        func sets(_ ex: PlannedExercise, _ delta: Int) {
            ex.sets = min(CheckInRules.maxSets, max(CheckInRules.minSets, ex.sets + delta))
        }
        func load(_ ex: PlannedExercise, factor: Double) {
            guard ex.loadKg > 0 else { return }
            let inc = ExerciseCatalog.exercise(ex.exerciseId)?.equipment.incrementKg ?? 2.5
            ex.loadKg = Rounding.nearest(ex.loadKg * factor, increment: inc)
        }
        func done(_ changed: [PlannedExercise], _ note: String, _ summary: String) -> String {
            for ex in changed {
                ex.reason = "Coach: \(note). " + ex.reason
                ex.syncPlannedSets()
            }
            program.updatedAt = .now
            try? context.save()
            return summary
        }

        switch action {
        case .deloadNextWeek:
            let all = rows(week: nextWeek)
            all.forEach { sets($0, -1); load($0, factor: 0.9) }
            return done(all, "early deload", "Week \(nextWeek) is now a deload: one set fewer and 10% lighter.")
        case .accessoriesMinusOneSet:
            let acc = rows(week: nextWeek).filter { $0.block >= 2 }
            acc.forEach { sets($0, -1) }
            return done(acc, "recovery", "Week \(nextWeek): one set fewer on accessories.")
        case let .mainLiftsLoadUp(pct):
            let main = rows(week: nextWeek).filter { $0.block == 1 }
            main.forEach { load($0, factor: 1 + pct / 100) }
            return done(main, "ready and easy", "Week \(nextWeek): main lifts up \(Format.kg(pct))%.")
        case let .legAccessoriesMinusOneSet(index):
            let acc = rows(week: profile.week).filter { $0.sessionIndex == index && $0.block >= 2 }
            acc.forEach { sets($0, -1) }
            return done(acc, "high step count", "Next leg day: one set fewer on accessories.")
        case let .addWalks(count):
            UserDefaults.standard.set(count, forKey: CoachingState.walksKey)
            return "An optional 10-minute easy walk is added after your next \(count) sessions."
        case let .swapExercise(id):
            guard let current = ExerciseCatalog.exercise(id),
                  let alt = SwapEstimator.alternatives(for: current, owned: profile.ownedEquipment).first
            else { return "No alternative found. Swap it from the exercise screen." }
            let affected = program.sortedWeeks.filter { $0.weekNumber >= profile.week }
                .flatMap { $0.sortedDays.flatMap(\.sortedExercises) }.filter { $0.exerciseId == id }
            affected.forEach { ExerciseSwap.apply(to: $0, newExercise: alt, from: current.equipment) }
            return done(affected, "joint pain", "\(current.name) is swapped for \(alt.name) for the rest of the block.")
        case let .sessionsMinusOneSet(indices):
            let hit = rows(week: nextWeek).filter { indices.contains($0.sessionIndex) }
            hit.forEach { sets($0, -1) }
            return done(hit, "soreness", "Week \(nextWeek): one set fewer in the sessions you were sore for.")
        case .firstTwoPlusOneSet:
            let days = program.sortedWeeks.first { $0.weekNumber == nextWeek }?.sortedDays ?? []
            let firstTwo = days.flatMap { Array($0.sortedExercises.prefix(2)) }
            firstTwo.forEach { sets($0, 1) }
            return done(firstTwo, "sessions too easy", "Week \(nextWeek): one more set on your first two exercises.")
        case .fewerDays:
            return "Open Change program to pick \(max(2, profile.daysPerWeek - 1)) days a week."
        }
    }
}
