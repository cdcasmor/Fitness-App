import Foundation
import SwiftData
import Testing
@testable import Monolith

private actor StubHTTPTransport: HTTPTransport {
    private(set) var requests: [URLRequest] = []
    private let responder: @Sendable (URLRequest) throws -> (Data, HTTPURLResponse)

    init(responder: @escaping @Sendable (URLRequest) throws -> (Data, HTTPURLResponse)) {
        self.responder = responder
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        return try responder(request)
    }
}

private final class InMemoryAuthStore: AuthTokenStorage, @unchecked Sendable {
    var stored: AuthSession?
    func save(_ session: AuthSession) { stored = session }
    func load() -> AuthSession? { stored }
    func clear() { stored = nil }
}

private func okJSON(_ object: Any, url: URL = URL(string: "https://example.supabase.co")!) -> (Data, HTTPURLResponse) {
    let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
    return (data, resp)
}

@Suite("C4 Accounts, Auth & Local-First LWW Sync")
struct AuthAndSyncTests {
    @Test func supabaseConfigReadsValuesAndDefaultsAppleFlagOff() {
        let placeholder = SupabaseConfig.from(infoDictionary: [
            "SUPABASE_URL": "https://your-project-ref.supabase.co",
            "SUPABASE_ANON_KEY": "your-supabase-anon-key",
            "APPLE_SIGN_IN_ENABLED": "NO"
        ])
        #expect(!placeholder.isConfigured)
        #expect(!placeholder.appleSignInEnabled)

        let configured = SupabaseConfig.from(infoDictionary: [
            "SUPABASE_URL": "https://staging.supabase.co",
            "SUPABASE_ANON_KEY": "anon-test-key",
            "APPLE_SIGN_IN_ENABLED": "YES"
        ])
        #expect(configured.isConfigured)
        #expect(configured.appleSignInEnabled)
    }

    @Test func authClientEmailOtpGoogleOAuthAndAccountDeleteWork() async throws {
        let config = SupabaseConfig(
            url: URL(string: "https://staging.supabase.co"),
            anonKey: "anon-test-key",
            appleSignInEnabled: false
        )
        let transport = StubHTTPTransport { req in
            let path = req.url?.path ?? ""
            if path.hasSuffix("/auth/v1/otp") { return okJSON([:]) }
            if path.hasSuffix("/auth/v1/verify") {
                return okJSON([
                    "access_token": "jwt-1",
                    "refresh_token": "ref-1",
                    "expires_in": 3600,
                    "user": ["id": "test-user-1", "email": "athlete@example.com"]
                ])
            }
            if path.hasSuffix("/auth/v1/user") {
                return okJSON(["id": "test-user-1", "email": "athlete@example.com"])
            }
            if path.hasSuffix("/v1/account") && req.httpMethod == "DELETE" {
                return okJSON(["deleted": true])
            }
            throw AuthError.serverError(500)
        }
        let client = AuthClient(config: config, apiBaseURL: URL(string: "https://api.example.com")!, transport: transport)

        try await client.sendEmailCode(email: "athlete@example.com")
        let otpSession = try await client.verifyEmailCode(email: "athlete@example.com", code: "123456")
        #expect(otpSession.userId == "test-user-1")
        #expect(otpSession.email == "athlete@example.com")

        let googleURL = try client.googleOAuthURL()
        let queryItems = URLComponents(url: googleURL, resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(queryItems.first(where: { $0.name == "provider" })?.value == "google")
        #expect(queryItems.first(where: { $0.name == "redirect_to" })?.value == "monolith://auth-callback")

        let callback = URL(string: "monolith://auth-callback#access_token=jwt-2&refresh_token=ref-2&expires_in=3600")!
        let oauthSession = try await client.completeOAuthCallback(url: callback)
        #expect(oauthSession.accessToken == "jwt-2")
        #expect(oauthSession.userId == "test-user-1")

        try await client.deleteAccount(accessToken: "jwt-2")
        let reqs = await transport.requests
        #expect(reqs.last?.httpMethod == "DELETE")
        #expect(reqs.last?.value(forHTTPHeaderField: "Authorization") == "Bearer jwt-2")
    }

    @Test func syncMergeResolvesLastWriteWinsOnUpdatedAt() {
        let t1 = Date(timeIntervalSince1970: 1_700_000_000)
        let t2 = t1.addingTimeInterval(60)

        #expect(SyncMerge.resolve(localUpdatedAt: t1, remoteUpdatedAt: t2) == .applyRemote)
        #expect(SyncMerge.resolve(localUpdatedAt: t2, remoteUpdatedAt: t1) == .keepLocal)
        #expect(SyncMerge.resolve(localUpdatedAt: t1, remoteUpdatedAt: t1) == .equal)

        let id = "11111111-1111-4111-8111-111111111111"
        let local = [SyncMerge.RemoteWorkoutLog(client_id: id, started_at: t1, ended_at: t1,
                                                total_volume_kg: 1000, notes: "LOCAL", updated_at: t1)]
        let remote = [SyncMerge.RemoteWorkoutLog(client_id: id, started_at: t1, ended_at: t1,
                                                 total_volume_kg: 1200, notes: "REMOTE", updated_at: t2)]
        let merged = SyncMerge.mergeWorkoutLogs(local: local, remote: remote)
        #expect(merged.count == 1)
        #expect(merged[0].notes == "REMOTE")
        #expect(merged[0].total_volume_kg == 1200)
    }

    @MainActor
    @Test func signOutClearsKeychainSessionAndLocalSwiftData() async throws {
        let schema = Schema([
            Profile.self,
            TrainingProgram.self,
            ProgramWeek.self,
            ProgramDay.self,
            PlannedExercise.self,
            PendingNsodSync.self,
            WorkoutLog.self,
            FoodEntry.self
        ])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        context.insert(Profile(experience: .beginner, daysPerWeek: 3, timezoneId: "UTC", units: .metric, equipment: [.dumbbell]))
        try context.save()

        let store = InMemoryAuthStore()
        store.save(AuthSession(accessToken: "tok", refreshToken: "ref", userId: "test-user-1",
                               email: "athlete@example.com", expiresAt: nil))
        let manager = AuthManager(store: store, client: AuthClient(config: SupabaseConfig(url: nil, anonKey: nil, appleSignInEnabled: false)))
        #expect(manager.isSignedIn)

        // Signing out keeps this phone's history (17 Dec) and routes back to Welcome.
        await manager.signOutKeepingLocal()
        #expect(!manager.isSignedIn)
        #expect(manager.signedOutExplicitly)
        #expect(store.load() == nil)
        #expect(try context.fetch(FetchDescriptor<Profile>()).count == 1)

        // A different account signing in on this phone gets a clean slate.
        UserDefaults.standard.set("test-user-1", forKey: AuthManager.ownerKey)
        await manager.setSignedIn(AuthSession(accessToken: "t2", refreshToken: "r2", userId: "test-user-2",
                                              email: "other@example.com", expiresAt: nil), context: context)
        #expect(try context.fetch(FetchDescriptor<Profile>()).isEmpty)
        #expect(!manager.signedOutExplicitly)
        UserDefaults.standard.removeObject(forKey: AuthManager.ownerKey)
    }
}
