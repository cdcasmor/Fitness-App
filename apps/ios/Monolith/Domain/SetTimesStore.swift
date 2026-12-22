import Foundation

/// When each set was finished (D-78), for the summary's heart rate chart. Kept in its own small file beside
/// the workout database so saved workouts are not touched. Workouts from before 22 Dec have no times.
struct SetTime: Codable, Equatable, Sendable {
    let exerciseId: String
    let setIndex: Int
    let doneAt: Date
}

final class SetTimesStore: @unchecked Sendable {
    static let shared = SetTimesStore()

    private let url: URL
    private let lock = NSLock()

    init(url: URL? = nil) {
        self.url = url ?? URL.applicationSupportDirectory.appendingPathComponent("set-times.json")
    }

    func times(for workout: UUID) -> [SetTime] {
        lock.withLock { load()[workout.uuidString] ?? [] }
    }

    func save(_ times: [SetTime], for workout: UUID) {
        guard !times.isEmpty else { return }
        lock.withLock {
            var all = load()
            all[workout.uuidString] = times
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? JSONEncoder().encode(all).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    func removeAll() { lock.withLock { try? FileManager.default.removeItem(at: url) } }

    private func load() -> [String: [SetTime]] {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([String: [SetTime]].self, from: $0) } ?? [:]
    }
}
