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
    private let backupService: BackupService

    init(store: any AuthTokenStorage = KeychainAuthStore.shared,
         methodStore: SignInMethodStore = SignInMethodStore(),
         client: AuthClient = AuthClient(),
         syncService: SyncService = SyncService(),
         backupService: BackupService = BackupService()) {
        self.store = store
        self.methodStore = methodStore
        self.client = client
        self.syncService = syncService
        self.backupService = backupService
        self.session = store.load()
        self.lastSignInMethod = methodStore.load()
    }

    var isSignedIn: Bool { session != nil }

    /// Set by an explicit sign-out so the app returns to Welcome while keeping this phone's history.
    var signedOutExplicitly = UserDefaults.standard.bool(forKey: AuthManager.signedOutKey) {
        didSet { UserDefaults.standard.set(signedOutExplicitly, forKey: AuthManager.signedOutKey) }
    }
    static let signedOutKey = "monolith.signedOutExplicitly"
    static let ownerKey = "monolith.localDataOwnerUserId"

    func setSignedIn(_ newSession: AuthSession, method: SignInMethod? = nil, context: ModelContext) async {
        // Local history belongs to one account: keep it for the same person, wipe it for someone else.
        let owner = UserDefaults.standard.string(forKey: Self.ownerKey)
        if let owner, owner != newSession.userId {
            ProgramStore.deleteAllData(in: context)
            ActiveSessionStore.shared.clear()
            Self.clearBodyData()
            BackupSentStore(userId: newSession.userId).clear()
        }
        // D-53: every sign-in merges the cloud backup in before anything is uploaded.
        UserDefaults.standard.removeObject(forKey: BackupService.restoredKey(newSession.userId))
        UserDefaults.standard.set(newSession.userId, forKey: Self.ownerKey)
        signedOutExplicitly = false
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
        await backupService.sync(session: session, in: context)
        isSyncing = false
    }

    /// Signs out and clears local SwiftData records after confirmation (C4).
    /// Signs out but keeps this phone's history (Cesar, 17 Dec: signing out had wiped his workouts).
    /// Data is removed only if a different account signs in, or via Delete account.
    func signOutKeepingLocal() async {
        if let token = session?.accessToken {
            await client.signOut(accessToken: token)
        }
        session = nil
        skippedAuthForLocalMode = false
        requiresReauthentication = false
        store.clear()
        ActiveSessionStore.shared.clear()
        signedOutExplicitly = true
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
        ActiveSessionStore.shared.clear()
        Self.clearBodyData()
        if let owner = UserDefaults.standard.string(forKey: Self.ownerKey) {
            BackupSentStore(userId: owner).clear()
            UserDefaults.standard.removeObject(forKey: BackupService.restoredKey(owner))
        }
        UserDefaults.standard.removeObject(forKey: Self.ownerKey)
    }

    /// Body readings, logs, targets and on-phone progress photos.
    private static func clearBodyData() {
        BodyCompStore.shared.replaceAll([])
        BodyLogStore.shared.replaceAll([])
        BodyLogStore.shared.setTargets(BodyTargets())
        ProgressPhotoStore.shared.deleteAll()
    }
}
