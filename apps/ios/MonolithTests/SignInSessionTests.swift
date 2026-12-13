import Foundation
import Testing
@testable import Monolith

private actor RefreshStubTransport: HTTPTransport {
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

private final class MemoryTokenStore: AuthTokenStorage, @unchecked Sendable {
    var stored: AuthSession?
    func save(_ session: AuthSession) { stored = session }
    func load() -> AuthSession? { stored }
    func clear() { stored = nil }
}

@Suite("U1 Sign-in Polish, Last Method & Keychain Auto-Refresh")
struct SignInSessionTests {
    private let config = SupabaseConfig(
        url: URL(string: "https://staging.supabase.co"),
        anonKey: "anon-test-key",
        appleSignInEnabled: false
    )

    @Test("Valid email enables Continue immediately including surrounding whitespace")
    func emailValidationAcceptsCleanAndTrimmedEmails() {
        #expect(AuthClient.isValidEmail("athlete@example.com"))
        #expect(AuthClient.isValidEmail("  athlete@example.com \n"))
        #expect(AuthClient.isValidEmail("first.last+tag@sub.example.co.uk"))
        #expect(!AuthClient.isValidEmail(""))
        #expect(!AuthClient.isValidEmail("athlete@"))
        #expect(!AuthClient.isValidEmail("athlete@example"))
        #expect(!AuthClient.isValidEmail("athlete@.com"))
        #expect(!AuthClient.isValidEmail("athlete@example..com"))
        #expect(!AuthClient.isValidEmail("two words@example.com"))
    }

    @Test("Remembers last sign-in method and orders it first")
    func lastUsedSignInMethodPersistsAndOrdersFirst() {
        let suite = "monolith.test.\(UUID().uuidString)"
        let store = SignInMethodStore(suiteName: suite)
        defer { store.clear() }

        #expect(store.load() == nil)
        #expect(SignInMethod.ordered(lastUsed: nil, includeApple: false) == [.google, .email])

        store.save(.email)
        #expect(store.load() == .email)
        #expect(SignInMethod.ordered(lastUsed: store.load(), includeApple: false) == [.email, .google])
        #expect(SignInMethod.ordered(lastUsed: .google, includeApple: true) == [.google, .apple, .email])
    }

    @MainActor
    @Test("Relaunch restores Keychain session and stays signed in without refresh when valid")
    func relaunchRestoresValidSession() async {
        let store = MemoryTokenStore()
        let now = Date(timeIntervalSince1970: 1_765_700_000)
        store.save(AuthSession(
            accessToken: "valid-access",
            refreshToken: "valid-refresh",
            userId: "test-user-1",
            email: "athlete@example.com",
            expiresAt: now.addingTimeInterval(3600)
        ))
        let transport = RefreshStubTransport { _ in
            Issue.record("Should not call refresh when access token is still fresh")
            throw URLError(.cancelled)
        }
        let manager = AuthManager(store: store, client: AuthClient(config: config, transport: transport))
        #expect(manager.isSignedIn)

        let ok = await manager.restoreAndRefreshIfNeeded(now: now)
        #expect(ok)
        #expect(manager.isSignedIn)
        #expect(manager.session?.accessToken == "valid-access")
        #expect(!manager.requiresReauthentication)
        #expect((await transport.requests).isEmpty)
    }

    @MainActor
    @Test("Expired access token silently refreshes and updates Keychain")
    func expiredTokenSilentlyRefreshes() async {
        let store = MemoryTokenStore()
        let now = Date(timeIntervalSince1970: 1_765_700_000)
        store.save(AuthSession(
            accessToken: "expired-access",
            refreshToken: "refresh-1",
            userId: "test-user-1",
            email: "athlete@example.com",
            expiresAt: now.addingTimeInterval(-60)
        ))
        let transport = RefreshStubTransport { req in
            let ok = """
            {"access_token":"fresh-access","refresh_token":"refresh-2","expires_in":3600,"user":{"id":"test-user-1","email":"athlete@example.com"}}
            """
            return (Data(ok.utf8), HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let manager = AuthManager(store: store, client: AuthClient(config: config, transport: transport))
        let ok = await manager.restoreAndRefreshIfNeeded(now: now)

        #expect(ok)
        #expect(manager.isSignedIn)
        #expect(manager.session?.accessToken == "fresh-access")
        #expect(manager.session?.refreshToken == "refresh-2")
        #expect(store.load()?.accessToken == "fresh-access")
        #expect(store.load()?.refreshToken == "refresh-2")
        let reqs = await transport.requests
        #expect(reqs.count == 1)
        #expect(reqs[0].url?.absoluteString.contains("grant_type=refresh_token") == true)
    }

    @MainActor
    @Test("Revoked refresh token clears Keychain and routes back to Welcome; offline error preserves session")
    func revokedRefreshClearsSessionWhileOfflinePreservesIt() async {
        let now = Date(timeIntervalSince1970: 1_765_700_000)
        let expired = AuthSession(
            accessToken: "exp", refreshToken: "revoked-ref",
            userId: "test-user-1", email: "athlete@example.com",
            expiresAt: now.addingTimeInterval(-10)
        )

        // 1. Offline error keeps cached session
        let offlineStore = MemoryTokenStore(); offlineStore.save(expired)
        let offlineTransport = RefreshStubTransport { _ in throw URLError(.notConnectedToInternet) }
        let offlineManager = AuthManager(store: offlineStore, client: AuthClient(config: config, transport: offlineTransport))
        let kept = await offlineManager.restoreAndRefreshIfNeeded(now: now)
        #expect(kept)
        #expect(offlineManager.isSignedIn)
        #expect(!offlineManager.requiresReauthentication)

        // 2. Revoked refresh token (HTTP 400/401) clears Keychain and flags re-auth
        let revokedStore = MemoryTokenStore(); revokedStore.save(expired)
        let revokedTransport = RefreshStubTransport { req in
            (Data("{}".utf8), HTTPURLResponse(url: req.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!)
        }
        let revokedManager = AuthManager(store: revokedStore, client: AuthClient(config: config, transport: revokedTransport))
        let ok = await revokedManager.restoreAndRefreshIfNeeded(now: now)
        #expect(!ok)
        #expect(!revokedManager.isSignedIn)
        #expect(revokedManager.requiresReauthentication)
        #expect(revokedStore.load() == nil)
    }
}
