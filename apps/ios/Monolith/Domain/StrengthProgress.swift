import Foundation

/// Strength progress (approved 18 Dec): estimated-1RM trend for your main lifts and a PR timeline. Pure.
enum StrengthProgress {
    /// Main movements, in the order they're shown. Each is represented by the exercise you've logged most.
    static let mainPatterns: [Pattern] = [.squat, .horizontalPush, .hinge, .verticalPush, .horizontalPull, .verticalPull]

    struct Lift: Identifiable, Equatable, Sendable {
        let exerciseId: String
        let name: String
        let history: HistoryMetrics.ExerciseHistory
        var id: String { exerciseId }
        var firstE1RM: Double { history.points.first(where: { $0.estimated1RMKg > 0 })?.estimated1RMKg ?? 0 }
        var latestE1RM: Double { history.points.last(where: { $0.estimated1RMKg > 0 })?.estimated1RMKg ?? 0 }
        var change: Double { latestE1RM - firstE1RM }
    }

    struct PR: Identifiable, Equatable, Sendable {
        let exerciseId: String
        let name: String
        let date: Date
        let loadKg: Double
        let reps: Int
        let e1RMKg: Double
        var id: String { "\(exerciseId)-\(Int(date.timeIntervalSince1970))" }
    }

    typealias Lookup = (String) -> (name: String, pattern: Pattern)?

    /// One lift per main pattern that you've logged at least twice (one session can't show progress).
    static func lifts(records: [HistoryMetrics.SessionRecord], lookup: Lookup) -> [Lift] {
        var sessionsById: [String: Int] = [:]
        for r in records { for id in Set(r.sets.map(\.exerciseId)) { sessionsById[id, default: 0] += 1 } }
        return mainPatterns.compactMap { pattern in
            let candidates = sessionsById.filter { $0.value >= 2 && lookup($0.key)?.pattern == pattern }
            guard let best = candidates.max(by: { $0.value == $1.value ? $0.key > $1.key : $0.value < $1.value }),
                  let info = lookup(best.key) else { return nil }
            return Lift(exerciseId: best.key, name: info.name,
                        history: HistoryMetrics.exerciseHistory(for: best.key, from: records))
        }
    }

    /// PRs newest first. An exercise's first session is a baseline, not a PR.
    static func recentPRs(records: [HistoryMetrics.SessionRecord], lookup: Lookup, limit: Int = 10) -> [PR] {
        let ids = Set(records.flatMap { $0.sets.map(\.exerciseId) })
        let prs = ids.flatMap { id -> [PR] in
            guard let name = lookup(id)?.name else { return [] }
            let points = HistoryMetrics.exerciseHistory(for: id, from: records).points
            return points.dropFirst().filter { $0.isPR && $0.estimated1RMKg > 0 }.map {
                PR(exerciseId: id, name: name, date: $0.date, loadKg: $0.bestLoadKg, reps: $0.bestReps, e1RMKg: $0.estimated1RMKg)
            }
        }
        return Array(prs.sorted { $0.date > $1.date }.prefix(limit))
    }

    /// Catalogue lookup used by the app.
    static func catalogLookup(_ id: String) -> (name: String, pattern: Pattern)? {
        ExerciseCatalog.exercise(id).map { ($0.name, $0.pattern) }
    }
}
