import Foundation
import SwiftData

/// Manages the persisted 6-week SwiftData program hierarchy and offline NSOD sync queue.
@MainActor
enum ProgramStore {
    static func nextWeek(after week: Int) -> Int {
        (max(1, week) % ProgramTemplate.totalWeeks) + 1
    }

    /// Runs on app launch: upgrades legacy flat installs to 6-week hierarchy and flushes offline queue.
    static func onLaunch(in context: ModelContext, profile: Profile,
                         client: any NsodServicing = NsodClient()) async {
        ensureSixWeekProgram(in: context, profile: profile)
        applyMesocycle(in: context, profile: profile)
        ProgramSchedule.refresh(in: context)
        WorkoutLiveActivityManager.endIfOrphaned()
        _ = await flushPendingSyncs(in: context, client: client)
    }

    /// Ensures a 6-week `TrainingProgram` exists, preserving any existing Week 1 targets on upgrade.
    static func ensureSixWeekProgram(in context: ModelContext, profile: Profile) {
        let existingPrograms = (try? context.fetch(FetchDescriptor<TrainingProgram>())) ?? []
        if !existingPrograms.isEmpty { return }

        let existingFlat = (try? context.fetch(FetchDescriptor<PlannedExercise>())) ?? []
        let program = ProgramTemplate.buildProgram(
            owned: profile.ownedEquipment, goal: profile.goal, daysPerWeek: profile.daysPerWeek
        )
        if !existingFlat.isEmpty {
            let week1ByKey = Dictionary(
                uniqueKeysWithValues: existingFlat.filter { $0.weekNumber == 1 }
                    .map { ("\($0.sessionIndex)-\($0.order)", $0) }
            )
            for week in program.weeks where week.weekNumber == 1 {
                for day in week.days {
                    for ex in day.exercises {
                        if let old = week1ByKey["\(ex.sessionIndex)-\(ex.order)"] {
                            ex.exerciseId = old.exerciseId
                            ex.sets = old.sets
                            ex.repsTarget = old.repsTarget
                            ex.loadKg = old.loadKg
                            ex.rpeTarget = old.rpeTarget
                            ex.prevTooHard = old.prevTooHard
                            ex.reason = old.reason
                            ex.syncPlannedSets()
                        }
                    }
                }
            }
            existingFlat.forEach { context.delete($0) }
        }
        applyMesocycle(to: program, experience: profile.experience, fromWeek: existingFlat.isEmpty ? 1 : 2)
        context.insert(program)
        try? context.save()
        ProgramSchedule.save(ProgramBuilder.schedule(of: program))
    }

    /// Deletes all user data (profile, program hierarchy, logs, food, pending syncs).
    static func deleteAllData(in context: ModelContext) {
        try? context.delete(model: TrainingProgram.self)
        try? context.delete(model: ProgramWeek.self)
        try? context.delete(model: ProgramDay.self)
        try? context.delete(model: PlannedExercise.self)
        try? context.delete(model: PendingNsodSync.self)
        try? context.delete(model: WorkoutLog.self)
        try? context.delete(model: FoodEntry.self)
        if context.container.schema.entities.contains(where: { $0.name == "CustomFood" }) {
            try? context.delete(model: CustomFood.self)
        }
        try? context.delete(model: Profile.self)
        SetTimesStore.shared.removeAll()
        try? context.save()
    }

    /// Replaces the entire active program (e.g., when equipment changes or AI generates a new block).
    /// `mesocycle`: give a new program its weekly planned RPE (D-73). A restored backup keeps its own numbers.
    static func replaceProgram(with program: TrainingProgram, in context: ModelContext, mesocycle: Bool = true) {
        if mesocycle {
            let experience = (try? context.fetch(FetchDescriptor<Profile>()))?.first?.experience ?? .intermediate
            applyMesocycle(to: program, experience: experience)
        }
        try? context.delete(model: TrainingProgram.self)
        try? context.delete(model: ProgramWeek.self)
        try? context.delete(model: ProgramDay.self)
        try? context.delete(model: PlannedExercise.self)
        context.insert(program)
        try? context.save()
        ProgramSchedule.save(ProgramBuilder.schedule(of: program))
    }

    /// Looks up the matching exercise slot in `targetWeek` for the given `sessionIndex` and `order`.
    static func slot(week: Int, sessionIndex: Int, order: Int, in context: ModelContext) -> PlannedExercise? {
        let predicate = #Predicate<PlannedExercise> {
            $0.weekNumber == week && $0.sessionIndex == sessionIndex && $0.order == order
        }
        return (try? context.fetch(FetchDescriptor(predicate: predicate)))?.first
    }

    /// Applies permanent exercise swap across current and future weeks of the active block.
    static func propagatePermanentSwap(from week: Int, sessionIndex: Int, order: Int,
                                       exerciseId: String, in context: ModelContext) {
        let predicate = #Predicate<PlannedExercise> {
            $0.weekNumber >= week && $0.sessionIndex == sessionIndex && $0.order == order
        }
        let rows = (try? context.fetch(FetchDescriptor(predicate: predicate))) ?? []
        for row in rows {
            row.exerciseId = exerciseId
            row.updatedAt = .now
        }
    }

    /// Applies one NSOD target to a `PlannedExercise` slot and updates its `plannedSets`.
    static func apply(target: NsodClient.Target, sets: Int, prevTooHard: Bool,
                      jointPain: Bool, to slot: PlannedExercise) {
        slot.sets = sets
        slot.loadKg = target.loadKg
        slot.repsTarget = target.repsTarget
        // The target week keeps its own planned RPE (D-73); NSOD's rpeTarget is last session's, copied forward.
        slot.prevTooHard = prevTooHard
        let painPrefix = jointPain ? "Joint pain reported — tap swap before your first set. " : ""
        slot.reason = painPrefix + target.reason
        slot.syncPlannedSets()
    }

    /// Retries all queued offline NSOD requests in FIFO order. Returns number of flushed batches.
    @discardableResult
    static func flushPendingSyncs(in context: ModelContext,
                                  client: any NsodServicing = NsodClient()) async -> Int {
        let descriptor = FetchDescriptor<PendingNsodSync>(sortBy: [SortDescriptor(\.createdAt)])
        let pending = (try? context.fetch(descriptor)) ?? []
        var flushed = 0

        for job in pending {
            do {
                let targets = try await client.next(context: job.nsodContext, items: job.items)
                for idx in targets.indices where idx < job.exerciseOrders.count {
                    let order = job.exerciseOrders[idx]
                    guard let targetSlot = slot(week: job.targetWeek, sessionIndex: job.sessionIndex,
                                                order: order, in: context) else { continue }
                    let sets = idx < job.checkInSets.count ? job.checkInSets[idx] : targetSlot.sets
                    let hard = idx < job.prevTooHardNext.count ? job.prevTooHardNext[idx] : false
                    let pain = job.jointPainExerciseId == targets[idx].exerciseId
                    apply(target: targets[idx], sets: sets, prevTooHard: hard, jointPain: pain, to: targetSlot)
                }
                context.delete(job)
                flushed += 1
            } catch {
                job.attempts += 1
            }
        }

        try? context.save()
        return flushed
    }
}
