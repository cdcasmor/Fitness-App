import Foundation

/// The 6-week block (docs/26_MESOCYCLE.md, D-73): effort rises week by week, then week 6 deloads.
/// One table drives the planned RPE of every session and the copy on the program overview, so the two always agree.
/// Effort is planned as reps in reserve (RIR = 10 − RPE; Zourdos 2016, Helms 2016): start with 3 in reserve,
/// end week 5 about 1 from failure, deload in week 6 (NSOD: same sets and reps, about 15% lighter, D-31).
extension Mesocycle {
    static let weeks = 6
    static let deloadRpe = 6.0

    struct Week: Equatable, Sendable {
        let week: Int
        let phase: String
        /// Planned effort for main lifts (rep ranges up to 6) and for accessories.
        let mainRpe: Double
        let accessoryRpe: Double
        let isDeload: Bool
        /// One plain sentence on what the week is for.
        let purpose: String
    }

    /// Base RPE for weeks 1–5. Beginners ramp more gently and stop at RPE 8.5: they misjudge closeness to
    /// failure more (Zourdos 2016) and still progress on load alone.
    private static func baseRpe(week: Int, experience: Experience) -> Double {
        let ramp: [Double] = experience == .beginner ? [7, 7, 7.5, 8, 8.5] : [7, 7.5, 8, 8.5, 9]
        return ramp[min(max(week, 1), 5) - 1]
    }

    /// Accessories (isolation work, rep ranges above 6) go half a point closer to failure on hypertrophy-led goals:
    /// proximity to failure matters more for muscle growth than for strength, and isolation sets carry little risk.
    private static func accessoryBump(goal: Goal) -> Double {
        goal == .hypertrophy || goal == .hybrid ? 0.5 : 0
    }

    static func week(_ week: Int, experience: Experience, goal: Goal) -> Week {
        if week >= weeks {
            return Week(week: week, phase: "Deload", mainRpe: deloadRpe, accessoryRpe: deloadRpe, isDeload: true,
                        purpose: "Same sessions about 15% lighter so fatigue clears and the strength you built shows.")
        }
        let main = baseRpe(week: week, experience: experience)
        let accessory = min(9.5, main + accessoryBump(goal: goal))
        let (phase, purpose): (String, String) = switch week {
        case 1, 2: ("Accumulation", "Build up volume with reps in reserve; lock in technique and working weights.")
        case 3, 4: ("Progression", "Add weight or reps each session while keeping 1–2 reps in reserve.")
        default: ("Overreach", "Hardest week, close to failure: beat your best numbers before the deload.")
        }
        return Week(week: week, phase: phase, mainRpe: main, accessoryRpe: accessory, isDeload: false, purpose: purpose)
    }

    static func outline(experience: Experience, goal: Goal) -> [Week] {
        (1...weeks).map { week($0, experience: experience, goal: goal) }
    }

    /// Planned RPE for one row.
    static func rpe(week: Int, repMax: Int, experience: Experience, goal: Goal) -> Double {
        let w = self.week(week, experience: experience, goal: goal)
        return repMax <= 6 ? w.mainRpe : w.accessoryRpe
    }

    /// "RPE 7 · 3 in reserve", or a range when main lifts and accessories differ.
    static func effortText(_ w: Week) -> String {
        func f(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v) }
        if w.isDeload { return "RPE \(f(w.mainRpe)) · light" }
        if w.mainRpe == w.accessoryRpe { return "RPE \(f(w.mainRpe)) · \(f(10 - w.mainRpe)) in reserve" }
        return "RPE \(f(w.mainRpe))–\(f(w.accessoryRpe))"
    }
}
