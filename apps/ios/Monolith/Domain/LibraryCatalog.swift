import Foundation

/// On-device protocol catalog and search/filter logic for Library (F-06, L1–L5).
enum LibraryCatalog {
    enum Filter: String, CaseIterable, Identifiable, Sendable {
        case all = "ALL"
        case strength = "STRENGTH"
        case endurance = "ENDURANCE"
        case quick = "QUICK"
        var id: String { rawValue }
    }

    enum Mode: String, CaseIterable, Identifiable, Sendable {
        case program = "MY PROGRAM"
        case exercises = "EXERCISES"
        var id: String { rawValue }
    }

    struct ProtocolItem: Identifiable, Equatable, Sendable {
        let id: String
        let title: String
        let subtitle: String
        let category: Filter
        let heroAsset: String
        let durationMinutes: Int
        let tagSummary: String
        let muscleTags: [String]
        let sessionIndex: Int?
        let overview: String
        let blocks: [String]
        /// R4-1: guided, auto-advancing timer blocks (empty = checklist session).
        var timedBlocks: [TimedBlock] = []
    }

    struct TimedBlock: Equatable, Sendable {
        let name: String
        let seconds: Int
        var isRest = false
    }

    /// Combines the user's active 4-session program with on-device endurance/conditioning protocols.
    static func allProtocols(goal: Goal, daysPerWeek: Int, bodyGoal: BodyGoal = .maintain, experience: Experience = .intermediate) -> [ProtocolItem] {
        let programItems: [ProtocolItem] = ProgramSchedule.sessions().enumerated().map { index, session in
            let exercises = session.exerciseIds.compactMap { ExerciseCatalog.exercise($0) }
            let patterns = Array(Set(exercises.map { $0.pattern.label })).sorted()
            let muscles = muscleKeywords(for: session.label, patterns: patterns)
            let estMin = max(30, session.exerciseIds.count * 7 + 8)
            return ProtocolItem(
                id: "session_\(index)",
                title: session.label,
                subtitle: "\(goal.label) · \(session.exerciseIds.count) EXERCISES",
                category: .strength,
                heroAsset: MediaAssets.workoutHero(forSessionLabel: session.label),
                durationMinutes: estMin,
                tagSummary: "STRENGTH · \(estMin) MIN · \(session.exerciseIds.count) EX",
                muscleTags: muscles,
                sessionIndex: index,
                overview: "Active \(daysPerWeek)-day block session driven by NSOD RPE progression.",
                blocks: ["Heavy compound", "Accessory", "Finisher"]
            )
        }
        let cardio = CardioPlanner.weeklyPlan(goal: bodyGoal, experience: experience).map(cardioItem)
        return programItems + cardio + conditioningProtocols + QuickSessionCatalog.items + AlternativesCatalog.items
    }

    /// Filters protocols by category chip (`ALL` / `STRENGTH` / `ENDURANCE`) and query string.
    static func filterProtocols(
        _ items: [ProtocolItem],
        category: Filter,
        query: String
    ) -> [ProtocolItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return items.filter { item in
            let matchesCategory = (category == .all) || (item.category == category)
                || (category == .quick && item.durationMinutes <= 20)
            guard matchesCategory else { return false }
            guard !q.isEmpty else { return true }
            let haystack = ([item.title, item.subtitle, item.tagSummary, item.overview] + item.muscleTags)
                .joined(separator: " ")
                .lowercased()
            return haystack.contains(q)
        }
    }

    /// Filters exercises in place by category chip (`ALL` / `STRENGTH` / `ENDURANCE`) and search query.
    static func filterExercises(
        _ exercises: [Exercise] = ExerciseCatalog.all,
        category: Filter = .all,
        query: String
    ) -> [Exercise] {
        let byCategory: [Exercise]
        switch category {
        case .all:
            byCategory = exercises
        case .strength:
            byCategory = exercises.filter { $0.equipment != .bodyweight }
        case .endurance:
            byCategory = exercises.filter { $0.equipment == .bodyweight || $0.pattern == .lunge || $0.pattern == .calf }
        case .quick:
            byCategory = exercises.filter { $0.equipment == .bodyweight || $0.equipment == .dumbbell }
        }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return byCategory }
        return byCategory.filter { ex in
            ex.name.lowercased().contains(q)
                || ex.pattern.label.lowercased().contains(q)
                || ex.equipment.label.lowercased().contains(q)
                || ex.id.lowercased().contains(q)
        }
    }

    /// C1: this week's programmed cardio as startable endurance protocols.
    static func cardioItem(_ c: CardioPlanner.Session) -> ProtocolItem {
        let isZ2 = c.kind == .zone2
        return ProtocolItem(
            id: "cardio_\(c.index)", title: "WEEKLY CARDIO \(c.index + 1) · \(c.kind.rawValue)",
            subtitle: "PROGRAMMED FOR YOUR GOAL · \(c.minutes) MIN", category: .endurance,
            heroAsset: MediaAssets.libraryTodayHero, durationMinutes: c.minutes,
            tagSummary: "CARDIO · \(c.minutes) MIN", muscleTags: ["CARDIO", c.kind.rawValue],
            sessionIndex: nil, overview: c.placement,
            blocks: isZ2 ? ["5 min easy", "\(c.minutes - 8) min conversational pace", "3 min cool-down"]
                : ["5 min easy", "8 × 30 s hard / 60 s easy", "3 min cool-down"]
        )
    }

    /// Short 2–3 character technical badge for exercise thumbnails without a generated image yet.
    static func equipmentBadge(for equipment: Equipment) -> String {
        switch equipment {
        case .barbell: "BB"
        case .dumbbell: "DB"
        case .machine: "MC"
        case .cable: "CB"
        case .bodyweight: "BW"
        }
    }

    private static func muscleKeywords(for label: String, patterns: [String]) -> [String] {
        let upper = label.uppercased()
        var base = patterns
        if upper.contains("UPPER") {
            base.append(contentsOf: ["CHEST", "BACK", "SHOULDERS", "ARMS", "UPPER BODY"])
        } else if upper.contains("LOWER") {
            base.append(contentsOf: ["QUADS", "HAMSTRINGS", "GLUTES", "CALVES", "LEGS", "LOWER BODY"])
        }
        return base
    }

    private static let conditioningProtocols: [ProtocolItem] = [
        ProtocolItem(
            id: "endurance_zone2",
            title: "AEROBIC BASE 40",
            subtitle: "ZONE 2 ENGINE · STEADY STATE",
            category: .endurance,
            heroAsset: MediaAssets.libraryTodayHero,
            durationMinutes: 40,
            tagSummary: "ENDURANCE · 40 MIN · Z2",
            muscleTags: ["CARDIO", "AEROBIC", "RUNNING", "ENDURANCE", "ENGINE"],
            sessionIndex: nil,
            overview: "Low-impact aerobic base session held at conversational Zone 2 heart rate to raise work capacity between heavy blocks.",
            blocks: ["5 min progressive warm-up", "30 min steady Zone 2", "5 min cooldown walk"]
        ),
        ProtocolItem(
            id: "endurance_threshold",
            title: "THRESHOLD 4×4",
            subtitle: "VO2 MAX INTERVALS · HIGH OUTPUT",
            category: .endurance,
            heroAsset: MediaAssets.libraryTodayHero,
            durationMinutes: 32,
            tagSummary: "ENDURANCE · 32 MIN · VO2",
            muscleTags: ["CARDIO", "INTERVALS", "VO2", "RUNNING", "CONDITIONING", "ENDURANCE"],
            sessionIndex: nil,
            overview: "Four 4-minute hard aerobic intervals with 3-minute active recovery to push maximal oxygen uptake without heavy eccentric fatigue.",
            blocks: ["6 min ramp warm-up", "4 × 4 min hard / 3 min easy", "4 min recovery"]
        ),
    ]
}
