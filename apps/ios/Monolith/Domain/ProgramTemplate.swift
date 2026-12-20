import Foundation

/// Starter 4-session upper/lower program in the 3-block structure (PRD §4 session rule, D-31):
/// Block 1 heavy compound 3–6 reps, Block 2 accessory 8–12, Block 3 finisher 12–15; all planned at RPE 8.5.
enum ProgramTemplate {
    struct Slot { let block: Int; let exerciseId: String }

    static let sessions: [(label: String, slots: [Slot])] = [
        ("UPPER A", [.init(block: 1, exerciseId: "bench_bb"), .init(block: 1, exerciseId: "row_bb"),
                     .init(block: 2, exerciseId: "incline_db"), .init(block: 2, exerciseId: "pulldown"),
                     .init(block: 2, exerciseId: "lateral_db"), .init(block: 3, exerciseId: "curl_db"),
                     .init(block: 3, exerciseId: "pushdown")]),
        ("LOWER A", [.init(block: 1, exerciseId: "squat_bb"), .init(block: 2, exerciseId: "rdl_bb"),
                     .init(block: 2, exerciseId: "split_squat_db"), .init(block: 3, exerciseId: "calf_m")]),
        ("UPPER B", [.init(block: 1, exerciseId: "ohp_bb"), .init(block: 1, exerciseId: "pullup"),
                     .init(block: 2, exerciseId: "bench_db"), .init(block: 2, exerciseId: "row_cable"),
                     .init(block: 2, exerciseId: "lateral_cable"), .init(block: 3, exerciseId: "curl_cable"),
                     .init(block: 3, exerciseId: "pushdown")]),
        ("LOWER B", [.init(block: 1, exerciseId: "deadlift_bb"), .init(block: 2, exerciseId: "leg_press"),
                     .init(block: 2, exerciseId: "rdl_db"), .init(block: 3, exerciseId: "calf_m")]),
    ]

    static func repRange(block: Int, goal: Goal = .hypertrophy) -> ClosedRange<Int> {
        switch block {
        case 1:
            switch goal {
            case .strength: 3...5
            case .hypertrophy: 6...10
            case .hybrid, .performance: 3...6
            }
        case 2: 8...12
        default: 12...15
        }
    }

    static func sets(block: Int) -> Int { block == 3 ? 2 : 3 }

    static let totalWeeks = 6

    static func label(sessionIndex: Int) -> String { sessions[sessionIndex % sessions.count].label }

    /// Builds planned exercises for a single week, swapping anything the user can't do with their equipment.
    static func build(owned: Set<Equipment>, week: Int = 1, goal: Goal = .hypertrophy) -> [PlannedExercise] {
        var out: [PlannedExercise] = []
        for (s, session) in sessions.enumerated() {
            for (o, slot) in session.slots.enumerated() {
                var id = slot.exerciseId
                if let ex = ExerciseCatalog.exercise(id), !owned.contains(ex.equipment),
                   let alt = SwapEstimator.alternatives(for: ex, owned: owned).first {
                    id = alt.id
                }
                let r = repRange(block: slot.block, goal: goal)
                out.append(PlannedExercise(weekNumber: week, sessionIndex: s, order: o, block: slot.block,
                                           exerciseId: id, sets: sets(block: slot.block), repMin: r.lowerBound,
                                           repMax: r.upperBound, rpeTarget: 8.5))
            }
        }
        return out
    }

    /// Builds the persisted 6-week program hierarchy (weeks -> days -> exercises -> planned sets).
    static func buildProgram(owned: Set<Equipment>, goal: Goal = .hypertrophy,
                             daysPerWeek: Int = 4) -> TrainingProgram {
        let program = TrainingProgram(goal: goal, daysPerWeek: daysPerWeek)
        program.periodizationRaw = "double_progression"
        for weekNumber in 1...totalWeeks {
            let week = ProgramWeek(weekNumber: weekNumber, isDeload: weekNumber == totalWeeks)
            week.program = program
            let weekExercises = build(owned: owned, week: weekNumber, goal: goal)
            for (s, session) in sessions.enumerated() {
                let day = ProgramDay(sessionIndex: s, label: session.label)
                day.week = week
                let dayExercises = weekExercises.filter { $0.sessionIndex == s }
                for ex in dayExercises { ex.day = day }
                day.exercises = dayExercises
                week.days.append(day)
            }
            program.weeks.append(week)
        }
        return program
    }
}
