import Foundation
import Security

/// Error thrown when an AI endpoint is invoked without a signed-in Supabase session (SEC1).
enum AiAuthError: LocalizedError, Equatable {
    case signedOut

    var errorDescription: String? {
        switch self {
        case .signedOut:
            return "Sign in to use AI features"
        }
    }
}

/// Reads the Supabase access token stored by KeychainAuthStore (`com.monolith.app.auth`)
/// and attaches `Authorization: Bearer <token>` to `/v1/ai/*` requests.
enum AiAuthToken {
    private struct StoredSession: Decodable {
        let accessToken: String
    }

    private static let service = "com.monolith.app.auth"
    private static let account = "supabase-session"

    static func loadAccessToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let stored = try? JSONDecoder().decode(StoredSession.self, from: data),
              !stored.accessToken.isEmpty else {
            return nil
        }
        return stored.accessToken
    }

    static func authorizedRequest(
        url: URL,
        method: String = "POST",
        timeout: TimeInterval = 20,
        tokenProvider: @Sendable () -> String? = AiAuthToken.loadAccessToken
    ) throws -> URLRequest {
        guard let token = tokenProvider(), !token.isEmpty else {
            throw AiAuthError.signedOut
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = timeout
        return request
    }
}
