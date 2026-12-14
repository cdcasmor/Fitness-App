import Foundation
import Security

/// Typed authentication errors with user-facing guidance (C4 + E1).
enum AuthError: Error, Equatable, Sendable {
    case notConfigured
    case invalidEmail
    case invalidCallback
    case invalidOrExpiredCode
    case rateLimited
    case serverError(Int)
    case missingSession

    var userMessage: String {
        switch self {
        case .notConfigured:
            "Cloud sign-in isn't configured in this build yet."
        case .invalidEmail:
            "Enter a valid email address."
        case .invalidCallback:
            "Sign-in callback didn't complete. Please try again."
        case .invalidOrExpiredCode:
            "That 6-digit code is incorrect or expired. Request a new code and try again."
        case .rateLimited:
            "Too many code requests. Wait a moment before requesting another code."
        case .serverError(let status):
            "Sign-in failed (HTTP \(status)). Check your connection and try again."
        case .missingSession:
            "Your session expired. Please sign in again."
        }
    }
}

/// Authenticated Supabase session tokens stored securely in the Keychain.
struct AuthSession: Codable, Equatable, Sendable {
    var accessToken: String
    var refreshToken: String
    var userId: String
    var email: String
    var expiresAt: Date?
    var fullName: String? = nil
    var avatarURL: String? = nil
}

protocol AuthTokenStorage: Sendable {
    func save(_ session: AuthSession)
    func load() -> AuthSession?
    func clear()
}

/// Keychain-backed session store for production use.
final class KeychainAuthStore: AuthTokenStorage, @unchecked Sendable {
    static let shared = KeychainAuthStore()
    private let service = "com.monolith.app.auth"
    private let account = "supabase-session"

    func save(_ session: AuthSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        clear()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    func load() -> AuthSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(AuthSession.self, from: data)
    }

    func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
