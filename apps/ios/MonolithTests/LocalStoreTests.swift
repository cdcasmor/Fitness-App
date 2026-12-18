import Foundation
import SwiftData
import Testing
@testable import Monolith

/// Audit 18 Dec: the local database opens through a versioned schema and never crashes the app.
@MainActor
@Suite("Local store safety")
struct LocalStoreTests {
    @Test func versionOneListsEveryModel() {
        #expect(MonolithSchemaV1.models.count == 10)
        #expect(MonolithMigrationPlan.schemas.count == 1)
    }

    @Test func opensInMemoryThroughTheMigrationPlan() {
        let container = LocalStore.open(inMemory: true)
        let context = ModelContext(container)
        context.insert(Profile(experience: .beginner, daysPerWeek: 3, timezoneId: "UTC", units: .metric, equipment: [.dumbbell]))
        #expect((try? context.fetchCount(FetchDescriptor<Profile>())) == 1)
    }

    @Test func moveAsideKeepsTheFilesUnderANewName() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let store = dir.appendingPathComponent("default.store")
        for suffix in ["", "-wal"] { FileManager.default.createFile(atPath: store.path + suffix, contents: Data([1])) }
        LocalStore.moveAside(store, now: Date(timeIntervalSince1970: 100))
        #expect(!FileManager.default.fileExists(atPath: store.path))
        #expect(FileManager.default.fileExists(atPath: store.path + ".unreadable-100"))
        #expect(FileManager.default.fileExists(atPath: store.path + "-wal.unreadable-100"))
    }
}
