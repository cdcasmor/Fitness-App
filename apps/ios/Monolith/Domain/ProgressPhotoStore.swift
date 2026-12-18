import Foundation

/// Private progress photos kept only on this phone (D-55). Files use complete data protection and are
/// excluded from iCloud device backups. Guardrails: one set per week, 12 sets kept on the phone.
struct ProgressPhotoSet: Codable, Equatable, Identifiable, Sendable {
    var id = UUID()
    var date: Date
    /// Angle titles that have a photo ("FRONT", "SIDE", "BACK").
    var angles: [String]
}

final class ProgressPhotoStore: @unchecked Sendable {
    static let shared = ProgressPhotoStore()
    static let maxSets = 12
    static let minDaysBetweenSets = 6

    enum AddDecision: Equatable, Sendable {
        case add
        /// A set exists from the last 6 days: the new photos replace it.
        case replaceRecent(UUID)
        /// 12 sets already: the oldest must be deleted first (ask before doing it).
        case needsRoom(oldest: UUID)
    }

    private let root: URL

    init(root: URL? = nil) {
        let base = root ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ProgressPhotos", isDirectory: true)
        self.root = base
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var url = base
        try? url.setResourceValues(values)
    }

    private var indexURL: URL { root.appendingPathComponent("index.json") }

    func sets() -> [ProgressPhotoSet] {
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode([ProgressPhotoSet].self, from: data) else { return [] }
        return list.sorted { $0.date < $1.date }
    }

    /// Pure guardrail decision for adding a set at `now`.
    static func decision(existing: [ProgressPhotoSet], now: Date) -> AddDecision {
        let sorted = existing.sorted { $0.date < $1.date }
        if let last = sorted.last, now.timeIntervalSince(last.date) < Double(minDaysBetweenSets) * 86_400 {
            return .replaceRecent(last.id)
        }
        if sorted.count >= maxSets, let oldest = sorted.first { return .needsRoom(oldest: oldest.id) }
        return .add
    }

    func decision(now: Date = .now) -> AddDecision { Self.decision(existing: sets(), now: now) }

    /// A weekly photo set is due when none was taken in the last 7 days (the dashboard camera shows a dot).
    static func isDue(existing: [ProgressPhotoSet], now: Date) -> Bool {
        guard let last = existing.map(\.date).max() else { return true }
        return now.timeIntervalSince(last) >= 7 * 86_400
    }

    func isDue(now: Date = .now) -> Bool { Self.isDue(existing: sets(), now: now) }

    /// Saves photos as a new set (or over the recent one). Call only after `.needsRoom` was confirmed and resolved.
    @discardableResult
    func save(photos: [String: Data], now: Date = .now) -> ProgressPhotoSet? {
        guard !photos.isEmpty else { return nil }
        var all = sets()
        if case let .replaceRecent(id) = decision(now: now) {
            removeFiles(id)
            all.removeAll { $0.id == id }
        }
        let set = ProgressPhotoSet(date: now, angles: photos.keys.sorted())
        let dir = root.appendingPathComponent(set.id.uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (angle, data) in photos {
            try? data.write(to: dir.appendingPathComponent("\(angle).jpg"), options: [.atomic, .completeFileProtection])
        }
        all.append(set)
        writeIndex(all)
        return set
    }

    func photo(setId: UUID, angle: String) -> Data? {
        try? Data(contentsOf: root.appendingPathComponent(setId.uuidString).appendingPathComponent("\(angle).jpg"))
    }

    func delete(id: UUID) {
        removeFiles(id)
        writeIndex(sets().filter { $0.id != id })
    }

    func deleteAll() {
        for set in sets() { removeFiles(set.id) }
        writeIndex([])
    }

    private func removeFiles(_ id: UUID) {
        try? FileManager.default.removeItem(at: root.appendingPathComponent(id.uuidString, isDirectory: true))
    }

    private func writeIndex(_ list: [ProgressPhotoSet]) {
        if let data = try? JSONEncoder().encode(list) {
            try? data.write(to: indexURL, options: [.atomic, .completeFileProtection])
        }
    }
}
