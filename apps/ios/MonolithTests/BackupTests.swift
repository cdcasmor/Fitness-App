import Foundation
import SwiftData
import Testing
@testable import Monolith

private actor RecordingTransport: HTTPTransport {
    private(set) var requests: [URLRequest] = []
    private let rows: Data
    private let headers: Data

    init(rows: Data = Data("[]".utf8), headers: Data = Data("[]".utf8)) {
        self.rows = rows
        self.headers = headers
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        let path = request.url?.absoluteString ?? ""
        let data = request.httpMethod == "GET" ? (path.contains("backup_items") ? rows : headers) : Data("[]".utf8)
        return (data, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }
}

@MainActor
private func makeContext() throws -> ModelContext {
    let schema = Schema([Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self,
                         PlannedExercise.self, PendingNsodSync.self, WorkoutLog.self, FoodEntry.self])
    return ModelContext(try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
}

private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

private func header(_ id: String, start: TimeInterval, minutes: Double) -> BackupMerge.LegacyHeader {
    .init(client_id: id, started_at: t0.addingTimeInterval(start),
          ended_at: t0.addingTimeInterval(start + minutes * 60), notes: "Upper A")
}

@Suite("D-53 Cloud backup")
@MainActor
struct BackupTests {
    @Test func pushPlanUploadsOnlyChangesAndMarksSmallDeletions() {
        let sent = ["food/a": "1", "food/b": "1", "workout/x": "1"]
        let plan = BackupMerge.pushPlan(current: ["food/a": "1", "food/c": "2", "workout/x": "9"], sent: sent)
        #expect(plan.upserts == ["food/c", "workout/x"])
        #expect(plan.tombstones == ["food/b"])
    }

    @Test func pushPlanNeverDeletesAWholeKindOrMostOfIt() {
        var sent: [String: String] = [:]
        for i in 0..<20 { sent["food/\(i)"] = "h" }
        sent["workout/w"] = "h"
        // Every workout vanished (store reset) and 15 of 20 food entries vanished: no deletions.
        var current: [String: String] = ["food/new": "n"]
        for i in 0..<5 { current["food/\(i)"] = "h" }
        let plan = BackupMerge.pushPlan(current: current, sent: sent)
        #expect(plan.tombstones.isEmpty)
        #expect(plan.upserts == ["food/new"])
    }

    @Test func legacyImportKeepsTheShorterOfOverlappingSessions() {
        let stuck = header("a", start: -3600, minutes: 177)   // left running for 2 h 57 min
        let real = header("b", start: 0, minutes: 27)         // the real 27-minute session
        let older = header("c", start: -86_400, minutes: 55)  // separate day
        let tiny = header("d", start: -50_000, minutes: 1)    // accidental start/stop
        let kept = BackupMerge.legacyToImport([stuck, real, older, tiny], knownIds: [])
        #expect(kept.map(\.client_id) == ["c", "b"])
        #expect(BackupMerge.legacyToImport([real], knownIds: ["b"]).isEmpty)
    }

    @Test func programRestoreRules() {
        #expect(BackupMerge.shouldRestoreProgram(remoteStamp: t0, localStamp: nil, localHasHistory: true))
        #expect(BackupMerge.shouldRestoreProgram(remoteStamp: t0, localStamp: t0.addingTimeInterval(9), localHasHistory: false))
        #expect(!BackupMerge.shouldRestoreProgram(remoteStamp: t0, localStamp: t0.addingTimeInterval(9), localHasHistory: true))
        #expect(BackupMerge.shouldRestoreProgram(remoteStamp: t0.addingTimeInterval(9), localStamp: t0, localHasHistory: true))
    }

    @Test func snapshotRoundTripsThroughRestoreOnAFreshPhone() throws {
        let phoneA = try makeContext()
        phoneA.insert(Profile(experience: .intermediate, daysPerWeek: 4, timezoneId: "UTC", units: .metric, equipment: []))
        let log = WorkoutLog(sessionLabel: "Upper A", weekNumber: 2, sessionIndex: 1, startedAt: t0,
                             endedAt: t0.addingTimeInterval(1620),
                             sets: [LoggedSet(exerciseId: "bench", setIndex: 0, loadKg: 80, reps: 8, rpe: 8.5)])
        phoneA.insert(log)
        let food = FoodEntry(name: "Oats", kcal: 380, proteinG: 13, carbsG: 60, fatG: 7, at: t0.addingTimeInterval(0.123))
        phoneA.insert(food)
        let program = ProgramTemplate.buildProgram(owned: [.barbell, .dumbbell], goal: .hypertrophy, daysPerWeek: 4)
        program.sortedWeeks.first?.sortedDays.first?.sortedExercises.first?.loadKg = 77.5
        phoneA.insert(program)
        try phoneA.save()

        let snapshot = BackupSnapshot.collect(in: phoneA, bodyComp: [])
        #expect(snapshot.keys.contains("workout/\(log.clientId.uuidString.lowercased())"))
        let rows = snapshot.map { key, item in
            let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
            return BackupRestorer.Row(kind: parts[0], clientId: parts[1], payload: item.payload, updatedAt: t0)
        }

        let phoneB = try makeContext()
        phoneB.insert(Profile(experience: .intermediate, daysPerWeek: 4, timezoneId: "UTC", units: .metric, equipment: []))
        phoneB.insert(ProgramTemplate.buildProgram(owned: [.dumbbell], goal: .hypertrophy, daysPerWeek: 4))
        try phoneB.save()
        let store = BodyCompStore(defaults: UserDefaults(suiteName: "backup-test")!, key: "r")
        BackupRestorer.apply(rows: rows, legacy: [header("z", start: 9000, minutes: 40)], in: phoneB, bodyCompStore: store)

        let logs = try phoneB.fetch(FetchDescriptor<WorkoutLog>())
        #expect(logs.count == 2)
        #expect(logs.first { $0.clientId == log.clientId }?.sets.first?.loadKg == 80)
        let foods = try phoneB.fetch(FetchDescriptor<FoodEntry>())
        #expect(foods.count == 1 && foods[0].kcal == 380)
        let restored = try #require(try phoneB.fetch(FetchDescriptor<TrainingProgram>()).first)
        #expect(restored.sortedWeeks.first?.sortedDays.first?.sortedExercises.first?.loadKg == 77.5)

        // Restoring twice adds nothing, and a re-snapshot hashes the same as the original.
        BackupRestorer.apply(rows: rows, legacy: [], in: phoneB, bodyCompStore: store)
        #expect(try phoneB.fetch(FetchDescriptor<FoodEntry>()).count == 1)
        let again = BackupSnapshot.collect(in: phoneB, bodyComp: [])
        let foodKey = try #require(snapshot.keys.first { $0.hasPrefix("food/") })
        #expect(again[foodKey]?.hash == snapshot[foodKey]?.hash)
    }

    @Test func deletedWorkoutsNeverComeBackFromOldSummaries() throws {
        let context = try makeContext()
        let tomb = BackupRestorer.Row(kind: "workout", clientId: "b", payload: Data("{}".utf8),
                                      updatedAt: t0, deleted: true)
        BackupRestorer.apply(rows: [tomb], legacy: [header("b", start: 0, minutes: 30)], in: context,
                             bodyCompStore: BodyCompStore(defaults: UserDefaults(suiteName: "backup-test2")!, key: "r"))
        #expect(try context.fetch(FetchDescriptor<WorkoutLog>()).isEmpty)
    }

    @Test func serviceRestoresBeforeItUploads() async throws {
        let context = try makeContext()
        context.insert(FoodEntry(name: "Rice", kcal: 200, proteinG: 4, carbsG: 44, fatG: 0, at: t0))
        try context.save()
        let headerJSON = "[{\"client_id\":\"\(UUID().uuidString)\",\"notes\":\"Lower A\","
            + "\"started_at\":\"2027-01-15T08:00:00.000+00:00\",\"ended_at\":\"2027-01-15T08:27:00+00:00\"}]"
        let transport = RecordingTransport(headers: Data(headerJSON.utf8))
        let config = SupabaseConfig(url: URL(string: "https://example.supabase.co"), anonKey: "anon",
                                    appleSignInEnabled: false)
        let service = BackupService(config: config, transport: transport)
        let session = AuthSession(accessToken: "tok", refreshToken: "ref", userId: "test-user-backup",
                                  email: "athlete@example.com", expiresAt: nil)
        UserDefaults.standard.removeObject(forKey: BackupService.restoredKey(session.userId))
        BackupSentStore(userId: session.userId).clear()

        await service.sync(session: session, in: context)
        let methods = await transport.requests.map { $0.httpMethod ?? "" }
        #expect(methods == ["GET", "GET", "POST"])
        #expect(try context.fetch(FetchDescriptor<WorkoutLog>()).first?.sessionLabel == "Lower A")

        // Nothing changed: the second sync uploads nothing.
        await service.sync(session: session, in: context)
        #expect(await transport.requests.count == 3)
        BackupSentStore(userId: session.userId).clear()
        UserDefaults.standard.removeObject(forKey: BackupService.restoredKey(session.userId))
    }

    @Test func bodyLogProvenanceFieldsRoundTripAndLegacyJsonDecodes() throws {
        let entry = BodyLogEntry(date: t0, weightKg: 81.2, bfPct: 16.5, source: .photoAI,
                                 confidence: 0.78, bfLowPct: 13.0, bfHighPct: 20.0)
        let data = try BackupSnapshot.encoder().encode(entry)
        let decoded = try JSONDecoder().decode(BodyLogEntry.self, from: data)
        #expect(decoded == entry)
        #expect(decoded.source == .photoAI && decoded.bfLowPct == 13.0 && decoded.bfHighPct == 20.0)

        let legacy = #"{"id":"00000000-0000-0000-0000-000000000001","date":1800000000,"weightKg":80.0}"#
        let fromLegacy = try JSONDecoder().decode(BodyLogEntry.self, from: Data(legacy.utf8))
        #expect(fromLegacy.weightKg == 80.0 && fromLegacy.source == nil && fromLegacy.confidence == nil)
    }
}
