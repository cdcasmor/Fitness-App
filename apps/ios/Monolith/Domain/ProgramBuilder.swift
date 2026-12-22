import Foundation

/// Builds the stored 6-week program straight from an AI program: its own session names and exercises in
/// every week (week 6 is the deload), with D-60 guards and equipment swaps. Replaces the old path that
/// poured the AI's week 1 into the starter template (wrong names, mixed sessions, duplicates).
enum ProgramBuilder {
    static func build(from response: AiProgramClient.ProgramResponse, owned: Set<Equipment>, goal: Goal,
                      daysPerWeek: Int, sessionLengthMin: Int, weeks: Int = ProgramTemplate.totalWeeks) -> TrainingProgram? {
        let sessions = response.sessions
            .sorted { $0.sessionIndex < $1.sessionIndex }
            .map { session -> (label: String, slots: [AiProgramClient.ExerciseSlot]) in
                let valid = session.exercises.sorted { $0.order < $1.order }
                    .filter { ExerciseCatalog.exercise($0.exerciseId) != nil }
                let kept = ProgramGuards.keep(valid.map { ($0.block, $0.exerciseId) }, sessionLengthMin: sessionLengthMin)
                return (session.label, kept.map { valid[$0] })
            }
            .filter { !$0.slots.isEmpty }
        guard !sessions.isEmpty else { return nil }

        let program = TrainingProgram(goal: goal, daysPerWeek: daysPerWeek)
        program.splitType = response.splitType.flatMap { SplitKind(rawValue: $0) }?.rawValue
        program.periodizationRaw = response.periodization
        program.whyItFits = Array((response.whyItFits ?? []).prefix(4))
        for weekNumber in 1...weeks {
            let week = ProgramWeek(weekNumber: weekNumber, isDeload: weekNumber == weeks)
            week.program = program
            for (s, session) in sessions.enumerated() {
                let day = ProgramDay(sessionIndex: s, label: session.label.uppercased())
                day.week = week
                day.exercises = session.slots.enumerated().map { o, slot in
                    let ex = PlannedExercise(weekNumber: weekNumber, sessionIndex: s, order: o, block: slot.block,
                                             exerciseId: swapped(slot.exerciseId, owned: owned), sets: slot.sets,
                                             repMin: slot.repMin, repMax: slot.repMax, rpeTarget: slot.rpeTarget)
                    ex.repsTarget = slot.repsTarget
                    ex.loadKg = slot.loadKg
                    if weekNumber < weeks { ex.reason = slot.reason }
                    ex.syncPlannedSets()
                    ex.day = day
                    return ex
                }
                week.days.append(day)
            }
            program.weeks.append(week)
        }
        return program
    }

    /// Same rule as the starter template: anything the lifter can't do with their equipment gets its first swap.
    static func swapped(_ id: String, owned: Set<Equipment>) -> String {
        guard let ex = ExerciseCatalog.exercise(id), !owned.contains(ex.equipment),
              let alt = SwapEstimator.alternatives(for: ex, owned: owned).first else { return id }
        return alt.id
    }

    /// Schedule entries for a built program (week 1).
    static func schedule(of program: TrainingProgram) -> [ProgramSchedule.Session] {
        guard let week = program.weeks.min(by: { $0.weekNumber < $1.weekNumber }) else { return [] }
        return schedule(of: week)
    }

    static func schedule(of week: ProgramWeek) -> [ProgramSchedule.Session] {
        week.sortedDays.map { day in
            let rows = day.sortedExercises
            return .init(label: day.label, exerciseIds: rows.map(\.exerciseId), blocks: rows.map(\.block))
        }
    }
}
