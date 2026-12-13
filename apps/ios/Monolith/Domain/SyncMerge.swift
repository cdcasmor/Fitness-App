import Foundation

/// Pure Last-Write-Wins (LWW) conflict resolution on `updated_at` for local-first sync (C4).
enum SyncMerge {
    enum Resolution: Equatable, Sendable {
        case keepLocal
        case applyRemote
        case equal
    }

    struct RemoteProfile: Codable, Equatable, Sendable {
        let id: String
        let display_name: String?
        let dob: String
        let sex: String?
        let height_cm: Double?
        let weight_kg: Double?
        let timezone: String
        let units: String
        let experience: String?
        let days_per_week: Int?
        let goal: String?
        let equipment: [String]?
        let limitations: String?
        let weekly_mileage_km: Double?
        let checkins_mandatory: Bool?
        let soreness_check: Bool?
        let completed_sessions: Int?
        let updated_at: Date
    }

    struct RemoteWorkoutLog: Codable, Equatable, Sendable {
        let client_id: String
        let started_at: Date
        let ended_at: Date?
        let total_volume_kg: Double?
        let notes: String?
        let updated_at: Date
    }

    /// Newer `updatedAt` timestamp wins; ties preserve local state to avoid unnecessary churn.
    static func resolve(localUpdatedAt: Date, remoteUpdatedAt: Date) -> Resolution {
        if remoteUpdatedAt > localUpdatedAt { return .applyRemote }
        if localUpdatedAt > remoteUpdatedAt { return .keepLocal }
        return .equal
    }

    /// Merges remote workout logs with local logs keyed by idempotent `client_id` using LWW.
    static func mergeWorkoutLogs(
        local: [RemoteWorkoutLog],
        remote: [RemoteWorkoutLog]
    ) -> [RemoteWorkoutLog] {
        var byId: [String: RemoteWorkoutLog] = [:]
        for item in local { byId[item.client_id] = item }
        for item in remote {
            if let existing = byId[item.client_id] {
                if resolve(localUpdatedAt: existing.updated_at, remoteUpdatedAt: item.updated_at) == .applyRemote {
                    byId[item.client_id] = item
                }
            } else {
                byId[item.client_id] = item
            }
        }
        return byId.values.sorted { $0.started_at > $1.started_at }
    }

    static func formatDob(_ date: Date) -> String {
        makeDobFormatter().string(from: date)
    }

    static func parseDob(_ raw: String) -> Date? {
        makeDobFormatter().date(from: raw)
    }

    private static func makeDobFormatter() -> DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        return f
    }
}
