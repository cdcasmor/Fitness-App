import Foundation

/// One body check-in (weight, body fat, and/or measurements). Any field can be left empty.
struct BodyLogEntry: Codable, Equatable, Identifiable, Sendable {
    enum Source: String, Codable, Equatable, Sendable {
        case manual, photoAI, scan
    }

    var id = UUID()
    var date: Date
    var weightKg: Double?
    var bfPct: Double?
    var waistCm: Double?
    var chestCm: Double?
    var hipsCm: Double?
    var armCm: Double?
    var thighCm: Double?
    /// M10 provenance & AI estimate bounds (optional so older local/cloud backups decode cleanly).
    var source: Source? = nil
    var confidence: Double? = nil
    var bfLowPct: Double? = nil
    var bfHighPct: Double? = nil

    var isEmpty: Bool {
        [weightKg, bfPct, waistCm, chestCm, hipsCm, armCm, thighCm].allSatisfy { $0 == nil }
    }

    /// Measurements in display order, for the log sheet and the latest-values grid.
    static var measurementFields: [MeasurementField] {
        [.init(label: "Waist", path: \.waistCm), .init(label: "Chest", path: \.chestCm),
         .init(label: "Hips", path: \.hipsCm), .init(label: "Arm", path: \.armCm),
         .init(label: "Thigh", path: \.thighCm)]
    }
}

struct MeasurementField: Identifiable {
    let label: String
    let path: WritableKeyPath<BodyLogEntry, Double?>
    var id: String { label }
}

/// Body goal targets set by the user (weight and/or body fat).
struct BodyTargets: Codable, Equatable, Sendable {
    var weightKg: Double?
    var bfPct: Double?
}

/// Local store for body logs and targets (JSON in UserDefaults, included in the cloud backup).
final class BodyLogStore: @unchecked Sendable {
    static let shared = BodyLogStore()
    static let entriesKey = "monolith.bodyLog.v1"
    static let targetsKey = "monolith.bodyTargets.v1"
    static let didChange = Notification.Name("monolith.bodyLogDidChange")

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func entries() -> [BodyLogEntry] {
        guard let data = defaults.data(forKey: Self.entriesKey),
              let list = try? JSONDecoder().decode([BodyLogEntry].self, from: data) else { return [] }
        return list.sorted { $0.date < $1.date }
    }

    func replaceAll(_ entries: [BodyLogEntry]) {
        let clean = entries.filter { !$0.isEmpty }.sorted { $0.date < $1.date }
        if let data = try? JSONEncoder().encode(clean) { defaults.set(data, forKey: Self.entriesKey) }
        NotificationCenter.default.post(name: Self.didChange, object: nil)
    }

    func upsert(_ entry: BodyLogEntry) {
        var all = entries().filter { $0.id != entry.id }
        all.append(entry)
        replaceAll(all)
    }

    func delete(id: UUID) {
        replaceAll(entries().filter { $0.id != id })
    }

    func targets() -> BodyTargets {
        guard let data = defaults.data(forKey: Self.targetsKey) else { return BodyTargets() }
        return (try? JSONDecoder().decode(BodyTargets.self, from: data)) ?? BodyTargets()
    }

    func setTargets(_ targets: BodyTargets) {
        if let data = try? JSONEncoder().encode(targets) { defaults.set(data, forKey: Self.targetsKey) }
        NotificationCenter.default.post(name: Self.didChange, object: nil)
    }
}
