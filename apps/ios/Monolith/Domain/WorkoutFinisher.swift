import Foundation
import SwiftData

/// Ends a workout: saves logged sets, asks NSOD for next week's targets, queues offline retries,
/// and applies check-in set changes (F-32) to the next occurrence in the 6-week program.
@MainActor
enum WorkoutFinisher {
    struct Result: Identifiable {
        let id = UUID()
        let name: String
        let did: String
        let next: String
        let reason: String
    }

    private struct PendingItem {
        let index: Int
        let order: Int
        let nextSets: Int
        let nextPrevTooHard: Bool
        let last: NsodClient.Last
    }

    static func finish(model: ActiveSessionModel, profile: Profile, answers: PostCheckInAnswers,
                       client: any NsodServicing = NsodClient()) async -> [Result] {
        let context = profile.modelContext
        // Finishing the same workout twice must not log a second copy or progress the program twice (17 Dec).
        if let context, WorkoutFinisher.isAlreadyLogged(startedAt: model.startedAt, in: context) { return [] }
        let currentWeek = model.weekNumber
        let targetWeek = ProgramStore.nextWeek(after: currentWeek)
        let isDeload = targetWeek == ProgramTemplate.totalWeeks

        var grouped: [Bool: [PendingItem]] = [:]
        var perfByIndex: [Int: SessionSummary.Performance] = [:]
        var nextSetsByIndex: [Int: Int] = [:]

        for (i, ex) in model.exercises.enumerated() {
            guard let perf = SessionSummary.performance(of: model.logged(for: i)),
                  let exercise = ExerciseCatalog.exercise(ex.exerciseId) else { continue }
            perfByIndex[i] = perf
            let p = ex.planned
            if ex.swapPermanent, let context {
                ProgramStore.propagatePermanentSwap(
                    from: currentWeek, sessionIndex: p.sessionIndex, order: p.order,
                    exerciseId: ex.exerciseId, in: context
                )
            }
            let nextSets = CheckInRules.nextSets(
                current: p.sets, soreness: model.soreness, difficulty: answers.difficulty
            )
            nextSetsByIndex[i] = nextSets
            let swappedToday = ex.exerciseId != p.exerciseId && !ex.swapPermanent
            // A readiness-deload day is a deliberate light day: hold targets, don't progress from it.
            guard !swappedToday, model.readiness != .deload else { continue }

            let last = NsodClient.Last(
                exerciseId: ex.exerciseId, sets: p.sets, reps: perf.reps, loadKg: perf.loadKg,
                avgRpe: perf.avgRpe, repMin: p.repMin, repMax: p.repMax, rpeTarget: p.rpeTarget,
                block: p.block, equipment: exercise.equipment.rawValue
            )
            grouped[p.prevTooHard, default: []].append(
                PendingItem(index: i, order: p.order, nextSets: nextSets,
                            nextPrevTooHard: perf.avgRpe >= 9.5, last: last)
            )
        }

        var targets: [Int: NsodClient.Target] = [:]
        var queuedIndices = Set<Int>()
        for (prevTooHard, items) in grouped {
            let ctx = NsodClient.Context(
                experience: profile.experienceRaw, weekInMeso: targetWeek,
                isDeloadWeek: isDeload, prevTooHard: prevTooHard
            )
            do {
                let out = try await client.next(context: ctx, items: items.map(\.last))
                for (item, target) in zip(items, out) { targets[item.index] = target }
            } catch {
                items.forEach { queuedIndices.insert($0.index) }
                if let context {
                    let syncJob = PendingNsodSync(
                        targetWeek: targetWeek, sessionIndex: model.sessionIndex, context: ctx,
                        items: items.map(\.last), exerciseOrders: items.map(\.order),
                        checkInSets: items.map(\.nextSets), prevTooHardNext: items.map(\.nextPrevTooHard),
                        jointPainExerciseId: answers.jointPainExerciseId
                    )
                    context.insert(syncJob)
                }
            }
        }

        var results: [Result] = []
        var allSets: [LoggedSet] = []
        for (i, ex) in model.exercises.enumerated() {
            let logged = model.logged(for: i)
            allSets += logged
            guard let perf = perfByIndex[i] else { continue }
            let p = ex.planned
            let nextSlot = context.flatMap {
                ProgramStore.slot(week: targetWeek, sessionIndex: p.sessionIndex, order: p.order, in: $0)
            } ?? p
            let swappedToday = ex.exerciseId != p.exerciseId && !ex.swapPermanent
            let nextSets = nextSetsByIndex[i] ?? nextSlot.sets
            let jointPain = answers.jointPainExerciseId == ex.exerciseId

            if let target = targets[i], !swappedToday {
                ProgramStore.apply(target: target, sets: nextSets, prevTooHard: perf.avgRpe >= 9.5,
                                   jointPain: jointPain, to: nextSlot)
                let inc = ExerciseCatalog.exercise(ex.exerciseId)?.equipment.incrementKg ?? 2.5
                if let bumped = CheckInRules.loadAfterTooEasy(
                    difficulty: answers.difficulty, block: p.block, isDeload: isDeload,
                    lastKg: perf.loadKg, targetKg: nextSlot.loadKg, incrementKg: inc) {
                    nextSlot.loadKg = bumped
                    nextSlot.reason = "Felt too easy — load up to \(Format.kg(bumped)) KG. " + nextSlot.reason
                    nextSlot.syncPlannedSets()
                }
            } else {
                nextSlot.sets = nextSets
                if nextSlot.loadKg == 0 && !swappedToday { nextSlot.loadKg = perf.loadKg }
                let baseReason = swappedToday ? "Swapped today only — target unchanged."
                    : queuedIndices.contains(i) ? "Queued for progression sync when back online."
                    : nextSlot.reason
                nextSlot.reason = (jointPain ? "Joint pain reported — tap swap before your first set. " : "") + baseReason
                nextSlot.syncPlannedSets()
            }

            let name = ExerciseCatalog.exercise(ex.exerciseId)?.name ?? ex.exerciseId
            results.append(Result(
                name: name,
                did: "\(perf.sets) × \(perf.reps) @ \(Format.kg(perf.loadKg)) KG · RPE \(Format.kg(perf.avgRpe))",
                next: "W\(targetWeek): \(nextSlot.sets) × \(nextSlot.repsTarget) @ \(Format.kg(nextSlot.loadKg)) KG",
                reason: nextSlot.reason
            ))
        }

        let log = WorkoutLog(sessionLabel: model.label, weekNumber: currentWeek,
                             sessionIndex: model.sessionIndex, startedAt: model.startedAt,
                             endedAt: .now, sets: allSets)
        log.sorenessRaw = model.soreness.rawValue
        log.difficultyRaw = answers.difficulty?.rawValue
        log.pumpRaw = answers.pump?.rawValue
        log.jointPainExerciseId = answers.jointPainExerciseId
        context?.insert(log)
        SetTimesStore.shared.save(model.setTimes, for: log.clientId)
        ScheduleStore.shared.finished(sessionIndex: model.sessionIndex, profile: profile, now: model.startedAt)
        try? context?.save()
        if let context { Task { await AuthManager.shared.syncNow(in: context) } }
        return results
    }

    /// True when a workout that started at this moment (to the second) is already in history.
    static func isAlreadyLogged(startedAt: Date, in context: ModelContext) -> Bool {
        let from = startedAt.addingTimeInterval(-1), to = startedAt.addingTimeInterval(1)
        let match = FetchDescriptor<WorkoutLog>(predicate: #Predicate { $0.startedAt >= from && $0.startedAt <= to })
        return ((try? context.fetchCount(match)) ?? 0) > 0
    }
}
