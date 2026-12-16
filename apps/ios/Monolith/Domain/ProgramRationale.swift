import Foundation

/// Explains a program before it starts (Cesar, 16 Dec): the split, weekly sets per movement,
/// and why — in plain language from the user's own onboarding answers. Pure.
enum ProgramRationale {
    struct Row: Equatable { let sessionIndex: Int; let order: Int; let name: String; let pattern: Pattern; let sets: Int; let repMin: Int; let repMax: Int }
    struct Session: Equatable { let label: String; let rows: [Row] }
    struct Summary: Equatable {
        let split: String
        let sessions: [Session]
        let weeklySets: [(String, Int)]
        let reasons: [String]
        static func == (a: Summary, b: Summary) -> Bool { a.split == b.split && a.sessions == b.sessions && a.reasons == b.reasons }
    }

    static func split(daysPerWeek: Int, sessionCount: Int) -> String {
        switch sessionCount {
        case 4: return daysPerWeek >= 4 ? "Upper / Lower, twice a week" : "Upper / Lower, rotating"
        case 3: return "Full body, three sessions"
        case 2: return "Full body A / B"
        default: return "\(sessionCount)-session rotation"
        }
    }

    static func summary(rows: [Row], labels: (Int) -> String, goal: Goal, experience: Experience, daysPerWeek: Int) -> Summary {
        let bySession = Dictionary(grouping: rows, by: \.sessionIndex)
        let sessions = bySession.keys.sorted().map { Session(label: labels($0), rows: bySession[$0]!.sorted { $0.order < $1.order }) }
        // A session repeats when there are more training days than distinct sessions.
        let repeats = Double(daysPerWeek) / Double(max(1, sessions.count))
        var perPattern: [String: Int] = [:]
        for r in rows { perPattern[r.pattern.label.capitalized, default: 0] += Int((Double(r.sets) * repeats).rounded()) }
        let weekly = perPattern.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }

        var reasons: [String] = []
        reasons.append("\(daysPerWeek) days a week → \(split(daysPerWeek: daysPerWeek, sessionCount: sessions.count).lowercased()), so each muscle is trained about twice a week.")
        switch goal {
        case .strength: reasons.append("Strength goal: heavy compounds first (3–6 reps), fewer accessories.")
        case .hypertrophy: reasons.append("Muscle goal: 8–12 rep accessory work and 10–20 hard sets per muscle per week.")
        case .hybrid: reasons.append("Hybrid goal: moderate lifting volume to leave room for conditioning.")
        case .performance: reasons.append("Performance goal: power-focused compounds with lower fatigue.")
        }
        switch experience {
        case .beginner: reasons.append("Beginner: fewer sets per exercise so technique and recovery come first.")
        case .intermediate: reasons.append("Intermediate: moderate volume, progressing weight or reps each week (NSOD).")
        case .advanced: reasons.append("Advanced: higher volume with planned deloads to manage fatigue.")
        }
        reasons.append("Week 6 is a deload: same exercises, lighter loads, to recover before the next block.")
        return Summary(split: split(daysPerWeek: daysPerWeek, sessionCount: sessions.count), sessions: sessions,
                       weeklySets: weekly, reasons: reasons)
    }
}
