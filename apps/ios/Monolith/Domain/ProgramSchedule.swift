import Foundation
import SwiftData

/// The active program's sessions (name + exercises), saved whenever a program is built, changed or restored.
/// Every screen and widget reads session names and counts from here instead of the starter template, so an
/// AI program ("Upper / Lower", 3 or 5 days) shows its own names and rotates through its own sessions.
enum ProgramSchedule {
    struct Session: Codable, Equatable, Sendable {
        let label: String
        let exerciseIds: [String]
        /// Block (1 main, 2 accessory, 3 finisher) per exercise; optional so older saves still decode.
        var blocks: [Int]? = nil

        func block(at i: Int) -> Int { blocks.flatMap { $0.indices.contains(i) ? $0[i] : nil } ?? 2 }
    }

    static let storageName = "monolith.programSchedule.v1"

    static func sessions(_ defaults: UserDefaults = .standard) -> [Session] {
        if let data = defaults.data(forKey: storageName),
           let saved = try? JSONDecoder().decode([Session].self, from: data), !saved.isEmpty {
            return saved
        }
        return ProgramTemplate.sessions.map {
            Session(label: $0.label, exerciseIds: $0.slots.map(\.exerciseId), blocks: $0.slots.map(\.block))
        }
    }

    static var count: Int { max(1, sessions().count) }

    static func session(_ index: Int) -> Session {
        let all = sessions()
        return all[((index % all.count) + all.count) % all.count]
    }

    static func label(_ index: Int) -> String { session(index).label }

    static func save(_ sessions: [Session], to defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(sessions) else { return }
        defaults.set(data, forKey: storageName)
    }

    /// Rebuilds the saved schedule from the stored program (its first week).
    @MainActor
    static func refresh(in context: ModelContext, defaults: UserDefaults = .standard) {
        let programs = (try? context.fetch(FetchDescriptor<TrainingProgram>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))) ?? []
        if let week = programs.first?.weeks.min(by: { $0.weekNumber < $1.weekNumber }), !week.days.isEmpty {
            save(ProgramBuilder.schedule(of: week), to: defaults)
            return
        }
        let flat = (try? context.fetch(FetchDescriptor<PlannedExercise>())) ?? []
        guard let firstWeek = flat.map(\.weekNumber).min() else { return }
        let byIndex = Dictionary(grouping: flat.filter { $0.weekNumber == firstWeek }, by: \.sessionIndex)
        let rebuilt = byIndex.keys.sorted().map { i -> Session in
            let rows = (byIndex[i] ?? []).sorted { $0.order < $1.order }
            return Session(label: ProgramTemplate.label(sessionIndex: i), exerciseIds: rows.map(\.exerciseId), blocks: rows.map(\.block))
        }
        if !rebuilt.isEmpty { save(rebuilt, to: defaults) }
    }
}
