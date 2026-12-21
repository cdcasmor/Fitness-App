import Foundation

/// Weekly muscle volume and the 6-week outline for `ProgramRationale` (M7). Pure.
extension ProgramRationale {
    static func targetVolumeRange(for goal: Goal) -> ClosedRange<Double> {
        switch goal {
        case .hypertrophy: 10.0...20.0
        case .hybrid: 8.0...18.0
        case .strength, .performance: 6.0...16.0
        }
    }

    /// Canonical muscle-group bucket so sub-regions (e.g. upper chest, side delts) roll up cleanly.
    static func muscleGroup(for raw: String) -> String {
        switch raw.lowercased() {
        case "chest", "upper chest": "Chest"
        case "lats", "upper back": "Back"
        case "shoulders", "front delts", "side delts", "rear delts", "rotator cuff": "Shoulders"
        case "quads": "Quads"
        case "hamstrings": "Hamstrings"
        case "glutes": "Glutes"
        case "biceps": "Biceps"
        case "triceps": "Triceps"
        case "calves": "Calves"
        case "core", "obliques", "hip flexors": "Core"
        case "lower back": "Lower Back"
        case "forearms": "Forearms"
        case "adductors": "Adductors"
        default: raw.capitalized
        }
    }

    /// Fractional weekly hard sets per muscle (primary = 1.0, secondary = 0.5; Pelland et al. 2026).
    static func muscleVolumes(rows: [Row], repeats: Double, goal: Goal) -> [MuscleVolume] {
        var totals: [String: Double] = [:]
        for row in rows {
            guard let info = ExerciseCatalog.info[row.exerciseId] else { continue }
            var seenPrimary: Set<String> = []
            for m in info.primary {
                let g = muscleGroup(for: m)
                if seenPrimary.insert(g).inserted {
                    totals[g, default: 0] += Double(row.sets) * repeats
                }
            }
            var seenSecondary: Set<String> = []
            for m in info.secondary {
                let g = muscleGroup(for: m)
                if !seenPrimary.contains(g), seenSecondary.insert(g).inserted {
                    totals[g, default: 0] += Double(row.sets) * repeats * 0.5
                }
            }
        }
        let target = targetVolumeRange(for: goal)
        return totals.map { muscle, raw in
            let rounded = (raw * 2).rounded() / 2
            let status: VolumeStatus = rounded < target.lowerBound ? .low : (rounded > target.upperBound ? .high : .optimal)
            return MuscleVolume(muscle: muscle, sets: rounded, status: status)
        }.sorted { $0.sets == $1.sets ? $0.muscle < $1.muscle : $0.sets > $1.sets }
    }

    static let sixWeekPlan: [WeekOutline] = [
        .init(week: 1, phase: "Accumulation", rpeRange: "RPE 7.5–8", focus: "Lock in working weights and form.", isDeload: false),
        .init(week: 2, phase: "Accumulation", rpeRange: "RPE 8", focus: "Match or beat reps with clean technique.", isDeload: false),
        .init(week: 3, phase: "Progression", rpeRange: "RPE 8–8.5", focus: "Push load or reps each session (NSOD).", isDeload: false),
        .init(week: 4, phase: "Progression", rpeRange: "RPE 8.5", focus: "Sustained progressive overload.", isDeload: false),
        .init(week: 5, phase: "Overreach", rpeRange: "RPE 8.5–9", focus: "Peak working effort before recovery.", isDeload: false),
        .init(week: 6, phase: "Deload", rpeRange: "RPE 6.5", focus: "Same lifts, lighter loads to shed fatigue.", isDeload: true),
    ]
}
