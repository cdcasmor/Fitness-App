import Foundation

/// Pure decisions for D-53 cloud backup: what to upload, what to mark deleted, what to restore.
enum BackupMerge {
    /// "kind/client_id" — one entry per `backup_items` row.
    typealias Key = String

    static func key(_ kind: BackupCodec.Kind, _ clientId: String) -> Key { "\(kind.rawValue)/\(clientId)" }

    static func kind(of key: Key) -> String { String(key.split(separator: "/", maxSplits: 1).first ?? "") }

    struct PushPlan: Equatable, Sendable {
        var upserts: [Key]
        var tombstones: [Key]
    }

    /// Uploads items whose content changed since the last successful upload, and marks items that
    /// disappeared from the phone as deleted. Guardrail: if a whole kind vanished, or most of it at
    /// once, the phone's store was probably reset rather than edited, so nothing is marked deleted.
    static func pushPlan(current: [Key: String], sent: [Key: String]) -> PushPlan {
        let upserts = current.filter { sent[$0.key] != $0.value }.map(\.key).sorted()
        var tombstones: [Key] = []
        let missing = sent.keys.filter { current[$0] == nil }
        let missingByKind = Dictionary(grouping: missing, by: kind(of:))
        for (kind, keys) in missingByKind {
            let sentCount = sent.keys.filter { self.kind(of: $0) == kind }.count
            let currentCount = current.keys.filter { self.kind(of: $0) == kind }.count
            guard currentCount > 0 else { continue }
            guard keys.count <= max(5, sentCount / 2) else { continue }
            tombstones += keys
        }
        return PushPlan(upserts: upserts, tombstones: tombstones.sorted())
    }

    /// Session summaries saved before full backup existed (header only, no sets).
    struct LegacyHeader: Codable, Equatable, Sendable {
        let client_id: String
        let started_at: Date
        let ended_at: Date?
        let notes: String?
    }

    static let legacyMinDuration: TimeInterval = 120
    static let legacyMaxDuration: TimeInterval = 6 * 3600

    /// Summaries to bring back as set-less sessions. Overlapping sessions are one workout that was
    /// left running: the shorter one is the real session and the longer one is dropped.
    static func legacyToImport(_ headers: [LegacyHeader], knownIds: Set<String>) -> [LegacyHeader] {
        let candidates = headers.filter { h in
            guard let end = h.ended_at, !knownIds.contains(h.client_id.lowercased()) else { return false }
            let duration = end.timeIntervalSince(h.started_at)
            return duration >= legacyMinDuration && duration <= legacyMaxDuration
        }
        let byLength = candidates.sorted { duration($0) < duration($1) }
        var kept: [LegacyHeader] = []
        for header in byLength where !kept.contains(where: { overlaps($0, header) }) {
            kept.append(header)
        }
        return kept.sorted { $0.started_at < $1.started_at }
    }

    /// The cloud program replaces the phone's when the phone has no history yet (fresh install,
    /// default program) or the cloud copy was edited more recently.
    static func shouldRestoreProgram(remoteStamp: Date, localStamp: Date?, localHasHistory: Bool) -> Bool {
        guard let localStamp else { return true }
        return !localHasHistory || remoteStamp > localStamp
    }

    private static func duration(_ h: LegacyHeader) -> TimeInterval {
        (h.ended_at ?? h.started_at).timeIntervalSince(h.started_at)
    }

    private static func overlaps(_ a: LegacyHeader, _ b: LegacyHeader) -> Bool {
        let aEnd = a.ended_at ?? a.started_at, bEnd = b.ended_at ?? b.started_at
        return a.started_at < bEnd && b.started_at < aEnd
    }
}
