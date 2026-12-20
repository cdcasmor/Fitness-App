import Foundation

/// Explains a program before it starts (owner, 16 Dec; M7 alignment): the split, fractional weekly hard sets
/// per muscle, 6-week block progression, and goal-aligned rationale derived strictly from actual planned rows. Pure.
enum ProgramRationale {
    struct Row: Equatable {
        let sessionIndex: Int
        let order: Int
        let exerciseId: String
        let name: String
        let pattern: Pattern
        let block: Int
        let sets: Int
        let repMin: Int
        let repMax: Int

        init(sessionIndex: Int, order: Int, exerciseId: String = "", name: String, pattern: Pattern,
             block: Int = 1, sets: Int, repMin: Int, repMax: Int) {
            self.sessionIndex = sessionIndex
            self.order = order
            self.exerciseId = exerciseId
            self.name = name
            self.pattern = pattern
            self.block = block
            self.sets = sets
            self.repMin = repMin
            self.repMax = repMax
        }
    }

    struct Session: Equatable { let label: String; let rows: [Row] }

    enum VolumeStatus: String, Equatable { case low, optimal, high }

    struct MuscleVolume: Equatable {
        let muscle: String
        let sets: Double
        let status: VolumeStatus

        var formattedSets: String {
            sets.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(sets))" : String(format: "%.1f", sets)
        }
    }

    struct WeekOutline: Equatable {
        let week: Int
        let phase: String
        let rpeRange: String
        let focus: String
        let isDeload: Bool
    }

    struct Summary: Equatable {
        let kind: SplitKind
        let split: String
        let periodizationLabel: String?
        let sessions: [Session]
        let weeklySets: [(String, Int)]
        let weeklyMuscleSets: [MuscleVolume]
        let weekPlan: [WeekOutline]
        let reasons: [String]
        /// True when the reasons are the AI's own "why it fits you" sentences (program.design 3.0.0+).
        let personal: Bool
        static func == (a: Summary, b: Summary) -> Bool {
            a.split == b.split && a.sessions == b.sessions && a.reasons == b.reasons &&
            a.weeklyMuscleSets == b.weeklyMuscleSets && a.periodizationLabel == b.periodizationLabel
        }
    }

    /// How often each muscle comes round in a week, in words.
    static func frequency(daysPerWeek: Int, sessionCount: Int) -> String {
        let times = Double(daysPerWeek) / Double(max(1, sessionCount))
        if times < 0.9 { return "each session comes round less than once a week" }
        return times < 1.6 ? "each session once a week" : "each session about twice a week"
    }

    static func targetVolumeRange(for goal: Goal) -> ClosedRange<Double> {
        switch goal {
        case .hypertrophy: 10.0...20.0
        case .hybrid: 8.0...18.0
        case .strength, .performance: 6.0...16.0
        }
    }

    static func periodizationLabel(for raw: String?) -> String? {
        switch raw {
        case "linear": "Linear progression"
        case "double_progression": "Double progression"
        case "undulating": "Undulating"
        default: nil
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

    /// Derives rep-range phrasing directly from the actual planned rows so overview copy never contradicts sessions.
    static func repRangeSummary(rows: [Row]) -> String? {
        guard !rows.isEmpty else { return nil }
        let b1 = rows.filter { $0.block == 1 }
        let acc = rows.filter { $0.block > 1 }
        let fmt: ([Row]) -> String? = { list in
            guard let lo = list.map(\.repMin).min(), let hi = list.map(\.repMax).max() else { return nil }
            return lo == hi ? "\(lo) reps" : "\(lo)–\(hi) reps"
        }
        if let main = fmt(b1), let other = fmt(acc), main != other {
            return "main lifts in \(main), accessories in \(other)"
        }
        return fmt(rows).map { "programmed in \($0)" }
    }

    static let sixWeekPlan: [WeekOutline] = [
        .init(week: 1, phase: "Accumulation", rpeRange: "RPE 7.5–8", focus: "Lock in working weights and form.", isDeload: false),
        .init(week: 2, phase: "Accumulation", rpeRange: "RPE 8", focus: "Match or beat reps with clean technique.", isDeload: false),
        .init(week: 3, phase: "Progression", rpeRange: "RPE 8–8.5", focus: "Push load or reps each session (NSOD).", isDeload: false),
        .init(week: 4, phase: "Progression", rpeRange: "RPE 8.5", focus: "Sustained progressive overload.", isDeload: false),
        .init(week: 5, phase: "Overreach", rpeRange: "RPE 8.5–9", focus: "Peak working effort before recovery.", isDeload: false),
        .init(week: 6, phase: "Deload", rpeRange: "RPE 6.5", focus: "Same lifts, lighter loads to shed fatigue.", isDeload: true),
    ]

    /// `storedKind` / `storedWhy` come from the AI when the program was designed (3.0.0+); otherwise the split is
    /// inferred and the reasons are built from the lifter's answers and actual planned rows.
    static func summary(rows: [Row], labels: (Int) -> String, goal: Goal, experience: Experience, daysPerWeek: Int,
                        sessionLengthMin: Int = 60, storedKind: String? = nil, storedWhy: [String] = [],
                        storedPeriodization: String? = nil) -> Summary {
        let bySession = Dictionary(grouping: rows, by: \.sessionIndex)
        let sessions = bySession.keys.sorted().map { Session(label: labels($0), rows: bySession[$0]!.sorted { $0.order < $1.order }) }
        let repeats = Double(daysPerWeek) / Double(max(1, sessions.count))
        var perPattern: [String: Int] = [:]
        for r in rows { perPattern[r.pattern.label.capitalized, default: 0] += Int((Double(r.sets) * repeats).rounded()) }
        let weekly = perPattern.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
        let muscles = muscleVolumes(rows: rows, repeats: repeats, goal: goal)
        let periodLabel = periodizationLabel(for: storedPeriodization)

        let kind = storedKind.flatMap(SplitKind.init(rawValue:))
            ?? SplitKind.infer(labels: sessions.map(\.label), patterns: sessions.map { $0.rows.map(\.pattern) })
        let headline = SplitKind.headline(kind, daysPerWeek: daysPerWeek, sessionLengthMin: sessionLengthMin)
        if !storedWhy.isEmpty {
            return Summary(kind: kind, split: headline, periodizationLabel: periodLabel, sessions: sessions,
                           weeklySets: weekly, weeklyMuscleSets: muscles, weekPlan: sixWeekPlan,
                           reasons: Array(storedWhy.prefix(4)), personal: true)
        }
        var reasons: [String] = []
        reasons.append("\(daysPerWeek) days a week on \(kind.label.lowercased()): \(frequency(daysPerWeek: daysPerWeek, sessionCount: sessions.count)).")
        let repNote = repRangeSummary(rows: rows)
        switch goal {
        case .strength:
            reasons.append("Strength goal: \(repNote ?? "heavy compounds first"), fewer accessories.")
        case .hypertrophy:
            reasons.append("Muscle goal: \(repNote ?? "moderate-to-high reps"), targeting 10–20 hard sets per muscle per week.")
        case .hybrid:
            reasons.append("Hybrid goal: \(repNote ?? "moderate lifting volume") to leave room for conditioning.")
        case .performance:
            reasons.append("Performance goal: \(repNote ?? "power-focused compounds") with controlled fatigue.")
        }
        switch experience {
        case .beginner: reasons.append("Beginner: fewer sets per exercise so technique and recovery come first.")
        case .intermediate: reasons.append("Intermediate: moderate volume, progressing weight or reps each week (NSOD).")
        case .advanced: reasons.append("Advanced: higher volume with planned deloads to manage fatigue.")
        }
        reasons.append("Week 6 is a deload: same exercises, lighter loads, to recover before the next block.")
        return Summary(kind: kind, split: headline, periodizationLabel: periodLabel, sessions: sessions,
                       weeklySets: weekly, weeklyMuscleSets: muscles, weekPlan: sixWeekPlan,
                       reasons: reasons, personal: false)
    }
}
