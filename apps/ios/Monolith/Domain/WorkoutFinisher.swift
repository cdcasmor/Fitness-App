import Foundation
import SwiftData

/// Ends a workout: logs sets, asks NSOD for next targets, applies check-in set changes (F-32).
@MainActor
enum WorkoutFinisher {
    struct Result: Identifiable {
        let id = UUID()
        let name: String
        let did: String
        let next: String
        let reason: String
    }

    static func finish(model: ActiveSessionModel, profile: Profile, answers: PostCheckInAnswers,
                       client: NsodClient = NsodClient()) async -> [Result] {
        var calls: [Bool: [(Int, NsodClient.Last)]] = [:]
        for (i, ex) in model.exercises.enumerated() {
            guard let perf = SessionSummary.performance(of: model.logged(for: i)),
                  let exercise = ExerciseCatalog.exercise(ex.exerciseId) else { continue }
            let p = ex.planned
            let last = NsodClient.Last(exerciseId: ex.exerciseId, sets: p.sets, reps: perf.reps,
                                       loadKg: perf.loadKg, avgRpe: perf.avgRpe, repMin: p.repMin,
                                       repMax: p.repMax, rpeTarget: p.rpeTarget, block: p.block,
                                       equipment: exercise.equipment.rawValue)
            calls[p.prevTooHard, default: []].append((i, last))
        }

        var targets: [Int: NsodClient.Target] = [:]
        var offline = false
        for (prevTooHard, items) in calls {
            let ctx = NsodClient.Context(experience: profile.experienceRaw, weekInMeso: profile.week,
                                         isDeloadWeek: profile.week == 6, prevTooHard: prevTooHard)
            do {
                let out = try await client.next(context: ctx, items: items.map(\.1))
                for (k, t) in zip(items.map(\.0), out) { targets[k] = t }
            } catch { offline = true }
        }

        var results: [Result] = []
        var allSets: [LoggedSet] = []
        for (i, ex) in model.exercises.enumerated() {
            let logged = model.logged(for: i)
            allSets += logged
            guard let perf = SessionSummary.performance(of: logged) else { continue }
            let p = ex.planned
            let swappedToday = ex.exerciseId != p.exerciseId && !ex.swapPermanent
            if ex.swapPermanent { p.exerciseId = ex.exerciseId }
            p.sets = CheckInRules.nextSets(current: p.sets, soreness: model.soreness, difficulty: answers.difficulty)
            if let t = targets[i], !swappedToday {
                p.loadKg = t.loadKg
                p.repsTarget = t.repsTarget
                p.prevTooHard = perf.avgRpe >= 9.5
                p.reason = t.reason
            } else {
                p.reason = swappedToday ? "Swapped today only — target unchanged."
                    : offline ? "Engine offline — target unchanged." : p.reason
                if p.loadKg == 0 { p.loadKg = perf.loadKg }
            }
            if answers.jointPainExerciseId == ex.exerciseId {
                p.reason = "Joint pain reported — tap swap before your first set. " + p.reason
            }
            let name = ExerciseCatalog.exercise(ex.exerciseId)?.name ?? ex.exerciseId
            results.append(Result(name: name,
                                   did: "\(perf.sets) × \(perf.reps) @ \(Format.kg(perf.loadKg)) KG · RPE \(Format.kg(perf.avgRpe))",
                                   next: "\(p.sets) × \(p.repsTarget) @ \(Format.kg(p.loadKg)) KG",
                                   reason: p.reason))
        }

        let log = WorkoutLog(sessionLabel: model.label, startedAt: model.startedAt, endedAt: .now, sets: allSets)
        log.sorenessRaw = model.soreness.rawValue
        log.difficultyRaw = answers.difficulty?.rawValue
        log.pumpRaw = answers.pump?.rawValue
        log.jointPainExerciseId = answers.jointPainExerciseId
        profile.modelContext?.insert(log)
        profile.completedSessions += 1
        try? profile.modelContext?.save()
        return results
    }
}
