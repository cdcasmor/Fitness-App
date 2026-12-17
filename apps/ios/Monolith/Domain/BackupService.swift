import Foundation
import SwiftData

/// D-53 full cloud backup over PostgREST (`public.backup_items`, own-rows RLS).
/// Restore runs once per account before the first upload, so a fresh phone never overwrites the cloud.
@MainActor
final class BackupService {
    let config: SupabaseConfig
    let transport: any HTTPTransport
    private var running = false

    init(config: SupabaseConfig = .current, transport: any HTTPTransport = URLSessionTransport()) {
        self.config = config
        self.transport = transport
    }

    static func restoredKey(_ userId: String) -> String { "monolith.backupRestored.\(userId)" }

    func sync(session: AuthSession, in context: ModelContext) async {
        guard config.isConfigured, !running else { return }
        running = true
        defer { running = false }
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: Self.restoredKey(session.userId)) {
            guard await restore(session: session, in: context) else { return }
            defaults.set(true, forKey: Self.restoredKey(session.userId))
        }
        await push(session: session, in: context)
    }

    // MARK: Upload

    func push(session: AuthSession, in context: ModelContext) async {
        let items = BackupSnapshot.collect(in: context)
        let current = items.mapValues(\.hash)
        let sentStore = BackupSentStore(userId: session.userId)
        var sent = sentStore.load()
        let plan = BackupMerge.pushPlan(current: current, sent: sent)
        let now = Date()
        var rows: [[String: Any]] = plan.upserts.compactMap { key in
            guard let item = items[key], let obj = try? JSONSerialization.jsonObject(with: item.payload) else { return nil }
            return row(key: key, payload: obj, deleted: false, at: now)
        }
        rows += plan.tombstones.map { row(key: $0, payload: [String: Any](), deleted: true, at: now) }
        for start in stride(from: 0, to: rows.count, by: 200) {
            let chunk = Array(rows[start..<min(start + 200, rows.count)])
            guard await upsert(chunk, session: session) else { return }
            for r in chunk {
                let key = "\(r["kind"] as? String ?? "")/\(r["client_id"] as? String ?? "")"
                if r["deleted"] as? Bool == true { sent[key] = nil } else { sent[key] = current[key] }
            }
            sentStore.save(sent)
        }
    }

    private func row(key: BackupMerge.Key, payload: Any, deleted: Bool, at: Date) -> [String: Any] {
        let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
        return ["kind": parts.first ?? "", "client_id": parts.last ?? "", "payload": payload,
                "deleted": deleted, "updated_at": ISO8601DateFormatter().string(from: at)]
    }

    private func upsert(_ rows: [[String: Any]], session: AuthSession) async -> Bool {
        guard var req = request("rest/v1/backup_items?on_conflict=user_id,kind,client_id", "POST", session),
              JSONSerialization.isValidJSONObject(rows),
              let body = try? JSONSerialization.data(withJSONObject: rows) else { return false }
        req.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
        req.httpBody = body
        guard let (_, resp) = try? await transport.send(req) else { return false }
        return (200..<300).contains(resp.statusCode)
    }

    // MARK: Download

    /// Returns false when the cloud can't be read, so nothing is uploaded until a restore succeeds.
    func restore(session: AuthSession, in context: ModelContext) async -> Bool {
        guard let rows = await fetchRows(session: session) else { return false }
        let headers = await fetchLegacyHeaders(session: session) ?? []
        BackupRestorer.apply(rows: rows, legacy: headers, in: context)
        return true
    }

    private func fetchRows(session: AuthSession) async -> [BackupRestorer.Row]? {
        var all: [BackupRestorer.Row] = []
        var offset = 0
        while true {
            let path = "rest/v1/backup_items?select=kind,client_id,payload,deleted,updated_at"
                + "&order=id&limit=1000&offset=\(offset)"
            guard let data = await get(path, session),
                  let list = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return nil }
            all += list.compactMap(BackupRestorer.Row.init(json:))
            if list.count < 1000 { return all }
            offset += 1000
        }
    }

    private func fetchLegacyHeaders(session: AuthSession) async -> [BackupMerge.LegacyHeader]? {
        guard let data = await get("rest/v1/workout_logs?select=client_id,started_at,ended_at,notes", session)
        else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { dec in
            let raw = try dec.singleValueContainer().decode(String.self)
            if let date = BackupRestorer.parseTimestamp(raw) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: dec.codingPath, debugDescription: "date"))
        }
        return try? decoder.decode([BackupMerge.LegacyHeader].self, from: data)
    }

    private func get(_ path: String, _ session: AuthSession) async -> Data? {
        guard let req = request(path, "GET", session),
              let (data, resp) = try? await transport.send(req), (200..<300).contains(resp.statusCode)
        else { return nil }
        return data
    }

    private func request(_ path: String, _ method: String, _ session: AuthSession) -> URLRequest? {
        guard let base = config.url, let anonKey = config.anonKey,
              let url = URL(string: path, relativeTo: base) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 30
        return req
    }
}

/// What was last uploaded (key -> payload hash), per account, in Application Support.
struct BackupSentStore {
    let userId: String

    private var url: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let safe = userId.filter { $0.isLetter || $0.isNumber || $0 == "-" }
        return dir.appendingPathComponent("backup-sent-\(safe).json")
    }

    func load() -> [String: String] {
        guard let url, let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }

    func save(_ map: [String: String]) {
        guard let url, let data = try? JSONEncoder().encode(map) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    func clear() {
        if let url { try? FileManager.default.removeItem(at: url) }
    }
}
