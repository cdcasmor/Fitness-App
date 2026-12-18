import Foundation

/// Plateau alerts (approved 18 Dec): an exercise in your program whose estimated 1RM hasn't beaten its earlier
/// best for its last 3 sessions. The card offers options (swap a variation, lighter week, other rep range);
/// NSOD still sets every number. Pure.
enum Plateau {
    static let sessions = 3

    struct Stall: Identifiable, Equatable, Sendable {
        let exerciseId: String
        let name: String
        let bestE1RMKg: Double
        var id: String { exerciseId }
    }

    static func stalls(records: [HistoryMetrics.SessionRecord], programIds: Set<String>,
                       lookup: StrengthProgress.Lookup) -> [Stall] {
        programIds.sorted().compactMap { id in
            let pts = HistoryMetrics.exerciseHistory(for: id, from: records).points.map(\.estimated1RMKg).filter { $0 > 0 }
            guard pts.count > sessions, let name = lookup(id)?.name else { return nil }
            let before = pts.dropLast(sessions).max() ?? 0
            let recent = pts.suffix(sessions).max() ?? 0
            return recent <= before + 0.5 ? Stall(exerciseId: id, name: name, bestE1RMKg: before) : nil
        }
    }
}
