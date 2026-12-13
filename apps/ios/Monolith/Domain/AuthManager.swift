import Foundation
import Observation
import SwiftData

/// Shared observable authentication & sync state coordinator (C4 + U1).
/// Restores Keychain session on launch and auto-refreshes expiring access tokens silently.
@Observable
@MainActor
final class AuthManager {
    static let shared = AuthManager()

    var session: AuthSession?
    var lastSignInMethod: SignInMethod?
    var skippedAuthForLocalMode = false
    var requiresReauthentication = false
    var isSyncing = false

    private let store: any AuthTokenStorage
    private let methodStore: SignInMethodStore
    private let client: AuthClient
    private let syncService: SyncService

    init(store: any AuthTokenStorage = KeychainAuthStore.shared,
         methodStore: SignInMethodStore = SignInMethodStore(),
         client: AuthClient = AuthClient(),
         syncService: SyncService = SyncService()) {
        self.store = store
        self.methodStore = methodStore
        self.client = client
        self.syncService = syncService
        self.session = store.load()
        self.lastSignInMethod = methodStore.load()
    }

    var isSignedIn: Bool { session != nil }

    func setSignedIn(_ newSession: AuthSession, method: SignInMethod? = nil, context: ModelContext) async {
        session = newSession
        requiresReauthentication = false
        store.save(newSession)
        if let method {
            lastSignInMethod = method
            methodStore.save(method)
        }
        isSyncing = true
        _ = await syncService.pullProfileIfNeeded(session: newSession, in: context)
        isSyncing = false
    }

    /// Restores the Keychain session and silently refreshes it if expired or within 5 min of expiry.
    /// Only a revoked refresh token clears the session and routes back to Welcome; transient network errors keep the user signed in.
    @discardableResult
    func restoreAndRefreshIfNeeded(now: Date = .now, leeway: TimeInterval = 300) async -> Bool {
        if session == nil { session = store.load() }
        guard let current = session else { return false }
        guard current.needsRefresh(now: now, leeway: leeway) else {
            requiresReauthentication = false
            return true
        }
        do {
            let refreshed = try await client.refreshSession(refreshToken: current.refreshToken)
            session = refreshed
            requiresReauthentication = false
            store.save(refreshed)
            return true
        } catch AuthError.revokedRefreshToken {
            session = nil
            store.clear()
            requiresReauthentication = true
            return false
        } catch {
            // Offline or temporary server issue — keep cached Keychain session and retry later.
            return true
        }
    }

    func syncNow(in context: ModelContext) async {
        _ = await restoreAndRefreshIfNeeded()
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
        requiresReauthentication = false
        store.clear()
        ProgramStore.deleteAllData(in: context)
    }
}
