import Foundation
import SwiftData

/// Builds the upload snapshot from local data (D-53). Payloads use sorted keys so hashes are stable.
enum BackupSnapshot {
    struct Item: Sendable {
        let payload: Data
        let hash: String
    }

    static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    static func collect(in context: ModelContext,
                        bodyComp: [BodyCompSmoothing.Reading] = BodyCompStore.shared.loadAll(),
                        bodyLog: BodyLogStore = .shared) -> [String: Item] {
        var out: [String: Item] = [:]
        let enc = encoder()
        func add<T: Encodable>(_ kind: BackupCodec.Kind, _ id: String, _ value: T) {
            guard let data = try? enc.encode(value) else { return }
            out[BackupMerge.key(kind, id)] = Item(payload: data, hash: BackupCodec.digest(data))
        }
        for log in (try? context.fetch(FetchDescriptor<WorkoutLog>())) ?? [] {
            let w = BackupCodec.workout(log)
            add(.workout, w.clientId, w)
        }
        for entry in (try? context.fetch(FetchDescriptor<FoodEntry>())) ?? [] {
            let f = BackupCodec.food(entry)
            add(.food, BackupCodec.foodId(f), f)
        }
        if let program = (try? context.fetch(FetchDescriptor<TrainingProgram>()))?.first {
            add(.program, "current", BackupCodec.program(program))
        }
        if let profile = (try? context.fetch(FetchDescriptor<Profile>()))?.first {
            add(.settings, "profile", BackupCodec.settings(profile))
        }
        for reading in bodyComp {
            add(.bodycomp, reading.id.uuidString.lowercased(), reading)
        }
        for entry in bodyLog.entries() {
            add(.bodycomp, "log-" + entry.id.uuidString.lowercased(), entry)
        }
        let targets = bodyLog.targets()
        if targets != BodyTargets() { add(.bodycomp, "targets", targets) }
        return out
    }
}

/// Applies a cloud backup to the phone: adds what's missing, keeps the newer copy of what exists.
@MainActor
enum BackupRestorer {
    struct Row: Sendable {
        let kind: String
        let clientId: String
        let payload: Data
        let updatedAt: Date
        var deleted = false

        init?(json: [String: Any]) {
            guard let kind = json["kind"] as? String, let id = json["client_id"] as? String,
                  let payload = json["payload"], JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload)
            else { return nil }
            self.kind = kind
            clientId = id
            self.payload = data
            updatedAt = (json["updated_at"] as? String).flatMap(BackupRestorer.parseTimestamp) ?? .distantPast
            deleted = json["deleted"] as? Bool ?? false
        }

        init(kind: String, clientId: String, payload: Data, updatedAt: Date, deleted: Bool = false) {
            self.kind = kind
            self.clientId = clientId
            self.payload = payload
            self.updatedAt = updatedAt
            self.deleted = deleted
        }
    }

    nonisolated static func parseTimestamp(_ raw: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: raw) { return d }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: raw)
    }

    static func apply(rows allRows: [Row], legacy: [BackupMerge.LegacyHeader], in context: ModelContext,
                      bodyCompStore: BodyCompStore = .shared, bodyLog: BodyLogStore = .shared) {
        let rows = allRows.filter { !$0.deleted }
        // Workouts deleted on any phone must not come back from old summaries.
        let deletedWorkouts = Set(allRows.filter { $0.deleted && $0.kind == "workout" }.map { $0.clientId.lowercased() })
        let dec = JSONDecoder()
        func decode<T: Decodable>(_ type: T.Type, _ kind: BackupCodec.Kind) -> [(Row, T)] {
            rows.filter { $0.kind == kind.rawValue }.compactMap { row in
                (try? dec.decode(T.self, from: row.payload)).map { (row, $0) }
            }
        }
        let localLogs = (try? context.fetch(FetchDescriptor<WorkoutLog>())) ?? []
        let hadHistory = !localLogs.isEmpty

        // Workouts: add missing, replace older copies.
        var byId = Dictionary(localLogs.map { ($0.clientId.uuidString.lowercased(), $0) }, uniquingKeysWith: { a, _ in a })
        for (_, w) in decode(BackupCodec.Workout.self, .workout) {
            let id = w.clientId.lowercased()
            if let local = byId[id] {
                guard w.updatedAt > local.updatedAt else { continue }
                context.delete(local)
            }
            let log = BackupCodec.makeLog(w)
            context.insert(log)
            byId[id] = log
        }
        for header in BackupMerge.legacyToImport(legacy, knownIds: Set(byId.keys).union(deletedWorkouts)) {
            let log = WorkoutLog(sessionLabel: header.notes ?? "Workout", startedAt: header.started_at,
                                 endedAt: header.ended_at ?? header.started_at, sets: [])
            log.clientId = UUID(uuidString: header.client_id) ?? UUID()
            context.insert(log)
        }

        // Food: add entries the phone doesn't have.
        let localFood = Set(((try? context.fetch(FetchDescriptor<FoodEntry>())) ?? [])
            .map { BackupCodec.foodId(BackupCodec.food($0)) })
        for (row, f) in decode(BackupCodec.Food.self, .food) where !localFood.contains(row.clientId) {
            context.insert(BackupCodec.makeFood(f))
        }

        // Program: cloud copy wins on a fresh phone or when it is newer.
        if let remote = decode(BackupCodec.Program.self, .program).first?.1 {
            let local = (try? context.fetch(FetchDescriptor<TrainingProgram>()))?.first
            let localStamp = local.map { BackupCodec.program($0).stamp }
            if BackupMerge.shouldRestoreProgram(remoteStamp: remote.stamp, localStamp: localStamp,
                                                localHasHistory: hadHistory) {
                ProgramStore.replaceProgram(with: BackupCodec.makeProgram(remote), in: context, mesocycle: false)
            }
        }

        // Settings: newer cloud copy wins.
        if let pair = decode(BackupCodec.Settings.self, .settings).first,
           let profile = (try? context.fetch(FetchDescriptor<Profile>()))?.first,
           !hadHistory || pair.0.updatedAt > profile.updatedAt {
            BackupCodec.apply(pair.1, to: profile)
        }

        // Body logs: union by id; targets only when none are set on the phone.
        let bodyRows = decode(BodyLogEntry.self, .bodycomp).filter { $0.0.clientId.hasPrefix("log-") }.map { $0.1 }
        if !bodyRows.isEmpty {
            let known = Set(bodyLog.entries().map(\.id))
            bodyLog.replaceAll(bodyLog.entries() + bodyRows.filter { !known.contains($0.id) })
        }
        if bodyLog.targets() == BodyTargets(),
           let t = decode(BodyTargets.self, .bodycomp).first(where: { $0.0.clientId == "targets" })?.1 {
            bodyLog.setTargets(t)
        }

        // Body comp: union by reading id.
        let remoteReadings = decode(BodyCompSmoothing.Reading.self, .bodycomp)
            .filter { !$0.0.clientId.hasPrefix("log-") && $0.0.clientId != "targets" }.map { $0.1 }
        if !remoteReadings.isEmpty {
            var merged = bodyCompStore.loadAll()
            let known = Set(merged.map(\.id))
            merged += remoteReadings.filter { !known.contains($0.id) }
            bodyCompStore.replaceAll(merged.sorted { $0.recordedAt < $1.recordedAt })
        }
        try? context.save()
    }
}
