import Foundation
import SwiftData

/// Versioned local database (audit 18 Dec). Today's models are version 1. Before changing a model in a
/// way SwiftData can't migrate by itself (renaming a property, adding a required one without a default,
/// changing a type): copy the current models into a frozen `MonolithSchemaV1` namespace, add
/// `MonolithSchemaV2` with the new shape, and add a `MigrationStage` below. Adding optional properties or
/// properties with defaults needs no new version.
enum MonolithSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self, PlannedExercise.self,
         PendingNsodSync.self, WorkoutLog.self, FoodEntry.self, CustomFood.self, QuickSessionLog.self]
    }
}

enum MonolithMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [MonolithSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

/// Opens the local store without ever crashing the app. If the store can't be opened (a broken migration,
/// a corrupt file), it is moved aside, not deleted, a fresh one is used, and the cloud backup is restored at
/// the next sync. Before this, a failed open crashed every launch until the app was reinstalled.
@MainActor
enum LocalStore {
    static let recoveredKey = "monolith.localStoreRecoveredAt"

    static func open(inMemory: Bool) -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: inMemory)
        let schema = Schema(versionedSchema: MonolithSchemaV1.self)
        if let container = try? ModelContainer(for: schema, migrationPlan: MonolithMigrationPlan.self, configurations: config) {
            return container
        }
        // A store written before an in-place additive change to V1 (new optional fields) can be refused by the
        // staged plan as an "unknown model version". Plain lightweight migration handles that case, so try it
        // before moving the store aside; the next launch then matches V1 and opens with the plan again.
        if !inMemory, let container = try? ModelContainer(for: schema, configurations: config) {
            return container
        }
        moveAside(config.url)
        UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: recoveredKey)
        if let owner = UserDefaults.standard.string(forKey: AuthManager.ownerKey) {
            UserDefaults.standard.removeObject(forKey: BackupService.restoredKey(owner)) // restore at next sync
        }
        if let container = try? ModelContainer(for: schema, migrationPlan: MonolithMigrationPlan.self, configurations: config) {
            return container
        }
        // Last resort: keep the app usable this session.
        let memory = ModelConfiguration(isStoredInMemoryOnly: true)
        // swiftlint:disable:next force_try
        return try! ModelContainer(for: schema, configurations: memory)
    }

    /// Renames the store and its -wal / -shm files to `<name>.unreadable-<time>`.
    static func moveAside(_ url: URL, now: Date = .now, fileManager: FileManager = .default) {
        let stamp = Int(now.timeIntervalSince1970)
        for suffix in ["", "-wal", "-shm"] {
            let from = URL(fileURLWithPath: url.path + suffix)
            guard fileManager.fileExists(atPath: from.path) else { continue }
            try? fileManager.moveItem(at: from, to: URL(fileURLWithPath: url.path + suffix + ".unreadable-\(stamp)"))
        }
    }
}
