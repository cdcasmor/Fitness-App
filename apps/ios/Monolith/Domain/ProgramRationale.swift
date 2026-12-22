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

    /// The week in words (owner, 22 Dec): the rotation, then how often each kind of day comes round.
    /// "Upper A · Lower A · Upper B · Lower B · Upper C · Lower C: upper and lower body each 3× a week."
    static func weekStructure(labels: [String], daysPerWeek: Int) -> String {
        let names = labels.map { $0.capitalized }
        let perSession = Double(daysPerWeek) / Double(max(1, names.count))
        func base(_ name: String) -> String {
            let parts = name.split(separator: " ")
            guard parts.count > 1, let last = parts.last, last.count == 1, last.first?.isLetter == true else { return name }
            return parts.dropLast().joined(separator: " ")
        }
        var order: [String] = []
        var counts: [String: Double] = [:]
        for n in names {
            let b = base(n)
            if counts[b] == nil { order.append(b) }
            counts[b, default: 0] += perSession
        }
        func times(_ v: Double) -> String {
            let r = (v * 2).rounded() / 2
            return r == r.rounded() ? "\(Int(r))×" : String(format: "%.1f×", r)
        }
        let rotation = names.joined(separator: " · ")
        if order.count < names.count, order.count <= 3 {
            var groups = order.map { $0.lowercased() }
            if groups == ["upper", "lower"] { groups = ["upper", "lower body"] }
            func list(_ items: [String]) -> String {
                items.count <= 2 ? items.joined(separator: " and ")
                    : items.dropLast().joined(separator: ", ") + " and " + items.last!
            }
            let same = Set(order.map { times(counts[$0] ?? 0) }).count == 1
            let tail = same
                ? "\(list(groups)) each \(times(counts[order[0]] ?? 0)) a week"
                : order.map { "\($0.lowercased()) \(times(counts[$0] ?? 0))" }.joined(separator: ", ") + " a week"
            return "\(rotation): \(tail)"
        }
        if perSession < 0.9 { return "\(rotation): each session comes round less than once a week" }
        return "\(rotation): each session \(times(perSession)) a week"
    }

    static func periodizationLabel(for raw: String?) -> String? {
        switch raw {
        case "linear": "Linear progression"
        case "double_progression": "Double progression"
        case "undulating": "Undulating"
        default: nil
        }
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
                           weeklySets: weekly, weeklyMuscleSets: muscles, weekPlan: weekPlan(experience: experience, goal: goal),
                           reasons: ["\(daysPerWeek) days a week on \(kind.label.lowercased()). \(weekStructure(labels: sessions.map(\.label), daysPerWeek: daysPerWeek))."]
                               + storedWhy.prefix(3), personal: true)
        }
        var reasons: [String] = []
        reasons.append("\(daysPerWeek) days a week on \(kind.label.lowercased()). \(weekStructure(labels: sessions.map(\.label), daysPerWeek: daysPerWeek)).")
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
                       weeklySets: weekly, weeklyMuscleSets: muscles, weekPlan: weekPlan(experience: experience, goal: goal),
                       reasons: reasons, personal: false)
    }
}
