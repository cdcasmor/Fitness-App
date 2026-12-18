import Foundation

/// Personal patterns (approved 18 Dec): how sleep and protein line up with your lifting. Shown only with at
/// least 4 weeks of data, 4+ sessions on each side and a difference of 5 % or more. It's a pattern in your
/// data, not proof of cause, and the copy says so. Pure.
enum PersonalPatterns {
    static let minSpanDays = 28
    static let minEach = 4
    static let minEffect = 0.05

    struct Insight: Identifiable, Equatable, Sendable {
        let id: String
        let text: String
        let effect: Double
    }

    /// Each session's strength relative to normal for you: the mean, over its exercises, of the session's best
    /// e1RM divided by that exercise's average e1RM across all sessions.
    static func sessionScores(_ records: [HistoryMetrics.SessionRecord]) -> [(Date, Double)] {
        var byExercise: [String: [Double]] = [:]
        for r in records {
            for (id, sets) in Dictionary(grouping: r.sets, by: \.exerciseId) {
                let best = sets.map { HistoryMetrics.estimated1RM(loadKg: $0.loadKg, reps: $0.reps) }.max() ?? 0
                if best > 0 { byExercise[id, default: []].append(best) }
            }
        }
        let mean = byExercise.mapValues { $0.reduce(0, +) / Double($0.count) }
        return records.compactMap { r in
            let ratios = Dictionary(grouping: r.sets, by: \.exerciseId).compactMap { id, sets -> Double? in
                let best = sets.map { HistoryMetrics.estimated1RM(loadKg: $0.loadKg, reps: $0.reps) }.max() ?? 0
                guard best > 0, let m = mean[id], m > 0, (byExercise[id]?.count ?? 0) >= 2 else { return nil }
                return best / m
            }
            return ratios.isEmpty ? nil : (r.startedAt, ratios.reduce(0, +) / Double(ratios.count))
        }
    }

    /// `sleepHours(day)` and `proteinHit(day)` answer for a calendar day (nil = unknown).
    static func insights(records: [HistoryMetrics.SessionRecord], calendar: Calendar,
                         sleepHours: (Date) -> Double?, proteinHit: (Date) -> Bool?) -> [Insight] {
        let scores = sessionScores(records)
        guard let first = scores.map(\.0).min(), let last = scores.map(\.0).max(),
              last.timeIntervalSince(first) >= Double(minSpanDays) * 86_400 else { return [] }
        var out: [Insight] = []
        if let e = effect(scores, split: { d in sleepHours(calendar.startOfDay(for: d)).map { $0 >= 7 } }) {
            out.append(Insight(id: "sleep", text: "After nights with 7 h+ sleep your sessions are \(percent(e)) \(e > 0 ? "stronger" : "weaker") than after shorter nights. A pattern in your data, not proof.", effect: e))
        }
        if let e = effect(scores, split: { d in
            calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: d)).flatMap(proteinHit)
        }) {
            out.append(Insight(id: "protein", text: "Sessions after a day at your protein target are \(percent(e)) \(e > 0 ? "stronger" : "weaker") than after a short day. A pattern in your data, not proof.", effect: e))
        }
        return out.sorted { abs($0.effect) > abs($1.effect) }
    }

    /// Relative difference (yes vs no group means), when both groups are big enough and it's ≥ 5 %.
    static func effect(_ scores: [(Date, Double)], split: (Date) -> Bool?) -> Double? {
        var yes: [Double] = [], no: [Double] = []
        for (d, s) in scores { switch split(d) { case true?: yes.append(s); case false?: no.append(s); case nil: break } }
        guard yes.count >= minEach, no.count >= minEach else { return nil }
        let a = yes.reduce(0, +) / Double(yes.count), b = no.reduce(0, +) / Double(no.count)
        guard b > 0 else { return nil }
        let e = a / b - 1
        return abs(e) >= minEffect ? e : nil
    }

    private static func percent(_ e: Double) -> String { "\(Int((abs(e) * 100).rounded()))%" }
}
