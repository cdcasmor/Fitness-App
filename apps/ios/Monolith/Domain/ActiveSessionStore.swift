import Foundation

/// Serializable snapshot of an in-progress workout so it survives app kill and relaunch (C3).
struct ActiveSessionSnapshot: Codable, Equatable, Sendable {
    struct SetSnapshot: Codable, Equatable, Sendable {
        var load: String
        var reps: String
        var rpe: Double
        var done: Bool
        var touched: Bool? = nil
        var repsTouched: Bool? = nil
        var doneAt: Date? = nil
    }

    struct ExerciseSnapshot: Codable, Equatable, Sendable {
        var order: Int
        var plannedExerciseId: String
        var exerciseId: String
        var swapPermanent: Bool
        var skipped: Bool
        var sets: [SetSnapshot]
        /// Today's target sets (optional: saves from before 17 Dec don't have it).
        var targetSets: Int?
        var sourceNote: String? = nil
    }

    var sessionIndex: Int
    var label: String
    var startedAt: Date
    var soreness: Soreness
    var mobility: Bool
    var accumulatedRestSeconds: Int
    var restEnds: Date?
    var expandedOrder: Int?
    var exercises: [ExerciseSnapshot]
    var unitsRaw: String? = nil
}

/// Persists and restores the active workout snapshot across app termination.
final class ActiveSessionStore: @unchecked Sendable {
    static let shared = ActiveSessionStore()
    static let defaultKey = "monolith.activeSessionSnapshot.v1"

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = ActiveSessionStore.defaultKey) {
        self.defaults = defaults
        self.key = key
    }

    func save(_ snapshot: ActiveSessionSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: key)
    }

    func load() -> ActiveSessionSnapshot? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(ActiveSessionSnapshot.self, from: data)
    }

    func clear() {
        defaults.removeObject(forKey: key)
    }
}
