import Foundation

/// C1: deterministic warm-up, cool-down and weekly cardio programming.
/// NSOD still owns every strength number — nothing here changes loads, sets or reps.
enum CardioPlanner {
    enum Kind: String, Sendable { case zone2 = "ZONE 2", intervals = "INTERVALS" }

    struct Session: Equatable, Sendable, Identifiable {
        let index: Int
        let kind: Kind
        let minutes: Int
        var id: Int { index }
        var placement: String {
            kind == .intervals ? "Rest day or after an upper session — never before heavy legs" : "Rest day or after lifting"
        }
    }

    /// Weekly cardio by body goal. Beginners do one session fewer (min 1); advanced add 5 min per session.
    static func weeklyPlan(goal: BodyGoal, experience: Experience) -> [Session] {
        let spec: (z2: Int, intervals: Int, z2Min: Int) = switch goal {
        case .cut: (3, 1, 30)
        case .recomp: (2, 1, 30)
        case .maintain: (2, 0, 30)
        case .strength: (2, 0, 25)
        case .leanBulk: (2, 0, 20)
        case .bulk: (1, 0, 20)
        }
        var z2 = spec.z2
        var intervals = spec.intervals
        if experience == .beginner {
            if intervals > 0 { intervals -= 1 } else { z2 = max(1, z2 - 1) }
        }
        let bonus = experience == .advanced ? 5 : 0
        let kinds = Array(repeating: Kind.zone2, count: z2) + Array(repeating: Kind.intervals, count: intervals)
        return kinds.enumerated().map { idx, kind in
            Session(index: idx, kind: kind, minutes: (kind == .zone2 ? spec.z2Min : 20) + bonus)
        }
    }

    static func weeklyMinutes(goal: BodyGoal, experience: Experience) -> Int {
        weeklyPlan(goal: goal, experience: experience).reduce(0) { $0 + $1.minutes }
    }

    /// Warm-up: 5 min general + ramp sets at fixed percentages of the first working weight.
    static func warmUp(firstExerciseName: String, workingKg: Double) -> [String] {
        let ramps = [(0.4, 8), (0.6, 5), (0.8, 3)].map { pct, reps in
            workingKg > 0 ? "\(format(workingKg * pct)) kg × \(reps)" : "\(Int(pct * 100))% × \(reps)"
        }
        return ["5 min easy bike, row or brisk walk", "Dynamic mobility for today's muscles (2–3 min)",
                "Ramp sets — \(firstExerciseName): " + ramps.joined(separator: ", ")]
    }

    static let coolDown = ["3 min easy walk or spin", "2 min stretch for the muscles you trained"]

    /// Rounds to the nearest 2.5 kg for display.
    static func format(_ kg: Double) -> String {
        let r = (kg / 2.5).rounded() * 2.5
        return r == r.rounded() ? String(Int(r)) : String(format: "%.1f", r)
    }
}
