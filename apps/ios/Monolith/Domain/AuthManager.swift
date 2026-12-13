import Foundation
import Observation
import SwiftData

/// Shared observable authentication & sync state coordinator (C4).
@Observable
@MainActor
final class AuthManager {
    static let shared = AuthManager()

    var session: AuthSession?
    var skippedAuthForLocalMode = false
    var isSyncing = false

    private let store: any AuthTokenStorage
    private let client: AuthClient
    private let syncService: SyncService

    init(store: any AuthTokenStorage = KeychainAuthStore.shared,
         client: AuthClient = AuthClient(),
         syncService: SyncService = SyncService()) {
        self.store = store
        self.client = client
        self.syncService = syncService
        self.session = store.load()
    }

    var isSignedIn: Bool { session != nil }

    func setSignedIn(_ newSession: AuthSession, context: ModelContext) async {
        session = newSession
        store.save(newSession)
        isSyncing = true
        _ = await syncService.pullProfileIfNeeded(session: newSession, in: context)
        isSyncing = false
    }

    func syncNow(in context: ModelContext) async {
        guard let session else { return }
        isSyncing = true
        await syncService.syncAll(session: session, in: context)
        isSyncing = false
    }

    /// Signs out and clears local SwiftData records after confirmation (C4).
    func signOutAndClearLocal(in context: ModelContext) async {
        if let token = session?.accessToken {
            await client.signOut(accessToken: token)
        }
        clearLocalState(in: context)
    }

    /// Calls Worker `DELETE /v1/account` (if signed in) and wipes all local data (C4).
    func deleteAccountAndClearLocal(in context: ModelContext) async throws {
        if let token = session?.accessToken {
            try await client.deleteAccount(accessToken: token)
        }
        clearLocalState(in: context)
    }

    private func clearLocalState(in context: ModelContext) {
        session = nil
        skippedAuthForLocalMode = false
        store.clear()
        try? context.delete(model: PlannedExercise.self)
        try? context.delete(model: WorkoutLog.self)
        try? context.delete(model: FoodEntry.self)
        try? context.delete(model: Profile.self)
        try? context.save()
    }
}
