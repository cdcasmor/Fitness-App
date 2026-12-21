import Foundation
import Observation

/// In-progress workout state with persistence snapshot, skip, add-set, and completed-set editing (C3).
@Observable
final class ActiveSessionModel: Identifiable {
    struct SetDraft: Identifiable {
        let id = UUID()
        var load: String
        var reps: String
        var rpe: Double
        var done = false
        /// The user typed in this set, so autofill must not overwrite it.
        var touched = false
    }

    struct ExerciseDraft: Identifiable {
        let id = UUID()
        let planned: PlannedExercise
        var exerciseId: String
        var sets: [SetDraft]
        var swapPermanent = false
        var skipped = false
        /// Today's target (after the readiness adjustment), fixed at the start. Deleting a set row doesn't lower
        /// it, so the summary reports the set as not done (tester bug, 17 Dec). 0 = unknown (old saves).
        var targetSets = 0
        /// One-line autoregulation explanation shown when the next untouched set changed (M1).
        var autofillNote: String? = nil
        /// Non-blocking RPE sanity warning when implied e1RM jumps or drops implausibly (Feedback #15).
        var rpeWarning: String? = nil

        var effectiveTarget: Int { targetSets > 0 ? targetSets : sets.count }
    }

    let id = UUID()
    let label: String
    let weekNumber: Int
    let sessionIndex: Int
    let startedAt: Date
    let soreness: Soreness
    let mobility: Bool
    /// NSOD v2: today's readiness adjustment (deload sessions do not feed progression).
    let readiness: ReadinessAdjust.Rule
    var exercises: [ExerciseDraft]
    var initialAccumulatedRestSeconds: Int = 0
    var initialRestEnds: Date?
    var initialExpandedOrder: Int?

    init(label: String, planned: [PlannedExercise], soreness: Soreness, mobility: Bool,
         weekNumber: Int? = nil, sessionIndex: Int? = nil, startedAt: Date = Date(),
         readiness: ReadinessAdjust.Rule = .none) {
        self.label = label
        self.weekNumber = weekNumber ?? planned.first?.weekNumber ?? 1
        self.sessionIndex = sessionIndex ?? planned.first?.sessionIndex ?? 0
        self.startedAt = startedAt
        self.soreness = soreness
        self.mobility = mobility
        self.readiness = readiness
        exercises = planned.map { p in
            let inc = ExerciseCatalog.exercise(p.exerciseId)?.equipment.incrementKg ?? 0
            let today = ReadinessAdjust.apply(
                .init(sets: p.sets, repsTarget: p.repsTarget, loadKg: p.loadKg, incrementKg: inc),
                deload: readiness == .deload, surplus: readiness == .surplus, deloadWeek: false).target
            let load = today.loadKg > 0 ? Format.kg(today.loadKg) : ""
            return ExerciseDraft(
                planned: p,
                exerciseId: p.exerciseId,
                sets: (0..<today.sets).map { _ in SetDraft(load: load, reps: "\(today.repsTarget)", rpe: p.rpeTarget) },
                targetSets: today.sets
            )
        }
    }

    var completedSets: Int {
        exercises.filter { !$0.skipped }.reduce(0) { $0 + $1.sets.filter(\.done).count }
    }

    /// Target sets, plus any added beyond the target; a deleted row still counts toward the total.
    var totalSets: Int {
        exercises.filter { !$0.skipped }.reduce(0) { $0 + max($1.effectiveTarget, $1.sets.count) }
    }

    func logged(for index: Int) -> [LoggedSet] {
        guard exercises.indices.contains(index) else { return [] }
        let ex = exercises[index]
        guard !ex.skipped else { return [] }
        return ex.sets.enumerated().compactMap { i, s in
            guard s.done, let load = Double(s.load.replacingOccurrences(of: ",", with: ".")),
                  let reps = Int(s.reps) else { return nil }
            return LoggedSet(exerciseId: ex.exerciseId, setIndex: i, loadKg: load, reps: reps, rpe: s.rpe)
        }
    }

    /// Appends an extra set copying the last set's values (or planned defaults).
    func addSet(at exerciseIndex: Int) {
        guard exercises.indices.contains(exerciseIndex) else { return }
        let p = exercises[exerciseIndex].planned
        let last = exercises[exerciseIndex].sets.last
        let load = last?.load ?? (p.loadKg > 0 ? Format.kg(p.loadKg) : "")
        let reps = last?.reps ?? "\(p.repsTarget)"
        let rpe = last?.rpe ?? p.rpeTarget
        exercises[exerciseIndex].sets.append(SetDraft(load: load, reps: reps, rpe: rpe, done: false))
    }

    /// Toggles skipping an exercise; skipped exercises are excluded from logged sets and NSOD.
    func toggleSkip(at exerciseIndex: Int) {
        guard exercises.indices.contains(exerciseIndex) else { return }
        exercises[exerciseIndex].skipped.toggle()
    }

    /// Edits load, reps, or RPE on any set (including already-completed sets) without unchecking it.
    func updateSet(exerciseIndex: Int, setIndex: Int, load: String, reps: String, rpe: Double) {
        guard exercises.indices.contains(exerciseIndex),
              exercises[exerciseIndex].sets.indices.contains(setIndex) else { return }
        exercises[exerciseIndex].sets[setIndex].load = load
        exercises[exerciseIndex].sets[setIndex].reps = reps
        exercises[exerciseIndex].sets[setIndex].rpe = rpe
    }

    func makeSnapshot(accumulatedRestSeconds: Int, restEnds: Date?,
                      expandedExerciseId: UUID?) -> ActiveSessionSnapshot {
        let expandedOrder = exercises.first(where: { $0.id == expandedExerciseId })?.planned.order
        return ActiveSessionSnapshot(
            sessionIndex: sessionIndex,
            label: label,
            startedAt: startedAt,
            soreness: soreness,
            mobility: mobility,
            accumulatedRestSeconds: accumulatedRestSeconds,
            restEnds: restEnds,
            expandedOrder: expandedOrder,
            exercises: exercises.map { ex in
                ActiveSessionSnapshot.ExerciseSnapshot(
                    order: ex.planned.order,
                    plannedExerciseId: ex.planned.exerciseId,
                    exerciseId: ex.exerciseId,
                    swapPermanent: ex.swapPermanent,
                    skipped: ex.skipped,
                    sets: ex.sets.map { .init(load: $0.load, reps: $0.reps, rpe: $0.rpe, done: $0.done, touched: $0.touched) },
                    targetSets: ex.targetSets > 0 ? ex.targetSets : nil
                )
            }
        )
    }

    /// Reconstructs an in-progress session from a saved snapshot and persisted planned exercises.
    static func restore(from snapshot: ActiveSessionSnapshot,
                        planned: [PlannedExercise]) -> ActiveSessionModel? {
        let forSession = planned
            .filter { $0.sessionIndex == snapshot.sessionIndex }
            .sorted { $0.order < $1.order }
        guard !forSession.isEmpty else { return nil }

        let byOrder = Dictionary(grouping: forSession, by: \.order).compactMapValues(\.first)
        let drafts: [ExerciseDraft] = snapshot.exercises.compactMap { exSnap in
            guard let slot = byOrder[exSnap.order]
                    ?? forSession.first(where: { $0.exerciseId == exSnap.plannedExerciseId }) else {
                return nil
            }
            let sets = exSnap.sets.map {
                SetDraft(load: $0.load, reps: $0.reps, rpe: $0.rpe, done: $0.done, touched: $0.touched ?? false)
            }
            return ExerciseDraft(
                planned: slot,
                exerciseId: exSnap.exerciseId,
                sets: sets,
                swapPermanent: exSnap.swapPermanent,
                skipped: exSnap.skipped,
                targetSets: exSnap.targetSets ?? 0
            )
        }
        guard !drafts.isEmpty else { return nil }

        let model = ActiveSessionModel(
            label: snapshot.label,
            planned: [],
            soreness: snapshot.soreness,
            mobility: snapshot.mobility,
            weekNumber: drafts.first?.planned.weekNumber ?? 1,
            sessionIndex: snapshot.sessionIndex,
            startedAt: snapshot.startedAt
        )
        model.exercises = drafts
        model.initialAccumulatedRestSeconds = snapshot.accumulatedRestSeconds
        model.initialRestEnds = snapshot.restEnds
        model.initialExpandedOrder = snapshot.expandedOrder
        return model
    }
}
