import Foundation
import Observation
import SwiftData

/// Local-first Supabase PostgREST sync service (LWW on `updated_at`, RLS enforces own rows).
@MainActor
final class SyncService {
    let config: SupabaseConfig
    let transport: any HTTPTransport

    init(config: SupabaseConfig = .current, transport: any HTTPTransport = URLSessionTransport()) {
        self.config = config
        self.transport = transport
    }

    /// Syncs profile, programs, sessions, and sets using LWW on `updated_at`. Safe to call offline.
    func syncAll(session: AuthSession, in context: ModelContext) async {
        guard config.isConfigured else { return }
        await syncProfile(session: session, in: context)
        await syncWorkoutLogs(session: session, in: context)
        try? context.save()
    }

    /// Pulls an existing cloud profile on sign-in so returning users skip onboarding.
    func pullProfileIfNeeded(session: AuthSession, in context: ModelContext) async -> Bool {
        guard config.isConfigured, let remote = await fetchRemoteProfile(session: session) else {
            return false
        }
        guard let expRaw = remote.experience, !expRaw.isEmpty else { return false }
        let existing = (try? context.fetch(FetchDescriptor<Profile>()))?.first
        let profile = existing ?? Profile(
            experience: Experience(rawValue: expRaw) ?? .intermediate,
            daysPerWeek: remote.days_per_week ?? 4,
            timezoneId: remote.timezone,
            units: Units(rawValue: remote.units) ?? .metric,
            equipment: (remote.equipment ?? []).compactMap(Equipment.init(rawValue:))
        )
        apply(remote: remote, to: profile)
        if existing == nil {
            context.insert(profile)
            let program = ProgramTemplate.buildProgram(
                owned: profile.ownedEquipment, goal: profile.goal, daysPerWeek: profile.daysPerWeek
            )
            context.insert(program)
            ProgramSchedule.save(ProgramBuilder.schedule(of: program))
        }
        await syncWorkoutLogs(session: session, in: context)
        try? context.save()
        return true
    }

    private func syncProfile(session: AuthSession, in context: ModelContext) async {
        guard let local = (try? context.fetch(FetchDescriptor<Profile>()))?.first else { return }
        if let remote = await fetchRemoteProfile(session: session),
           SyncMerge.resolve(localUpdatedAt: local.updatedAt, remoteUpdatedAt: remote.updated_at) == .applyRemote {
            apply(remote: remote, to: local)
            return
        }
        await pushProfile(local, session: session)
    }

    private func fetchRemoteProfile(session: AuthSession) async -> SyncMerge.RemoteProfile? {
        guard let req = makeRequest(path: "rest/v1/profiles?id=eq.\(session.userId)&select=*",
                                    method: "GET", session: session) else { return nil }
        guard let (data, resp) = try? await transport.send(req), (200..<300).contains(resp.statusCode) else {
            return nil
        }
        let decoder = Self.makeDecoder()
        return (try? decoder.decode([SyncMerge.RemoteProfile].self, from: data))?.first
    }

    private func pushProfile(_ profile: Profile, session: AuthSession) async {
        let payload = SyncMerge.RemoteProfile(
            id: session.userId,
            display_name: profile.displayName,
            dob: SyncMerge.formatDob(profile.dob),
            sex: profile.sexRaw,
            height_cm: profile.heightCm > 0 ? profile.heightCm : nil,
            weight_kg: profile.weightKg > 0 ? profile.weightKg : nil,
            timezone: profile.timezoneId,
            units: profile.unitsRaw,
            experience: profile.experienceRaw,
            days_per_week: profile.daysPerWeek,
            goal: profile.goalRaw,
            equipment: profile.equipmentRaw,
            limitations: profile.limitations,
            weekly_mileage_km: profile.weeklyMileageKm,
            checkins_mandatory: profile.checkinsMandatory,
            soreness_check: profile.sorenessCheck,
            completed_sessions: profile.completedSessions,
            updated_at: profile.updatedAt
        )
        guard var req = makeRequest(path: "rest/v1/profiles?on_conflict=id", method: "POST", session: session) else {
            return
        }
        req.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
        req.httpBody = try? Self.makeEncoder().encode(payload)
        _ = try? await transport.send(req)
    }

    private func syncWorkoutLogs(session: AuthSession, in context: ModelContext) async {
        let locals = (try? context.fetch(FetchDescriptor<WorkoutLog>())) ?? []
        for log in locals {
            let volume = log.sets.reduce(0.0) { $0 + $1.loadKg * Double($1.reps) }
            let row = SyncMerge.RemoteWorkoutLog(
                client_id: log.clientId.uuidString.lowercased(),
                started_at: log.startedAt,
                ended_at: log.endedAt,
                total_volume_kg: volume,
                notes: log.sessionLabel,
                updated_at: log.updatedAt
            )
            guard var req = makeRequest(path: "rest/v1/workout_logs?on_conflict=user_id,client_id",
                                        method: "POST", session: session) else { continue }
            req.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")
            req.httpBody = try? Self.makeEncoder().encode(row)
            _ = try? await transport.send(req)
        }
    }

    private func apply(remote: SyncMerge.RemoteProfile, to local: Profile) {
        local.displayName = remote.display_name ?? local.displayName
        if let parsedDob = SyncMerge.parseDob(remote.dob) { local.dob = parsedDob }
        if let sex = remote.sex { local.sexRaw = sex }
        if let h = remote.height_cm { local.heightCm = h }
        if let w = remote.weight_kg { local.weightKg = w }
        local.timezoneId = remote.timezone
        local.unitsRaw = remote.units
        if let exp = remote.experience { local.experienceRaw = exp }
        if let days = remote.days_per_week { local.daysPerWeek = days }
        if let goal = remote.goal { local.goalRaw = goal }
        if let eq = remote.equipment, !eq.isEmpty { local.equipmentRaw = eq }
        local.limitations = remote.limitations ?? local.limitations
        if let km = remote.weekly_mileage_km { local.weeklyMileageKm = km }
        if let c = remote.checkins_mandatory { local.checkinsMandatory = c }
        if let s = remote.soreness_check { local.sorenessCheck = s }
        if let done = remote.completed_sessions, done != local.completedSessions {
            local.completedSessions = done
            if let context = local.modelContext { ScheduleStore.shared.rebuild(profile: local, in: context) }
        }
        local.updatedAt = remote.updated_at
    }

    private func makeRequest(path: String, method: String, session: AuthSession) -> URLRequest? {
        guard let base = config.url, let anonKey = config.anonKey,
              let url = URL(string: path, relativeTo: base) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 15
        return req
    }

    private static func makeDecoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    private static func makeEncoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }
}
