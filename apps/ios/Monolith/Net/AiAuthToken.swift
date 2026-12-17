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

    /// Supabase access tokens expire after ~1 h; refresh before every AI call so a long-open app
    /// never sends an expired token (which the Worker rejects with 401).
    static func refreshIfNeeded() async {
        _ = await AuthManager.shared.restoreAndRefreshIfNeeded()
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

/// Non-200 from an AI route, with the status so the UI can say what actually went wrong.
struct AiHTTPError: LocalizedError, Equatable {
    let status: Int
    /// Server error code (D-58: premium_required, ai_allowance, ai_budget, ai_paused, ai_quota…).
    var code: String? = nil
    /// day / month / week / ever, for allowance and budget errors.
    var scope: String? = nil
    var resetsAt: Date? = nil
    var errorDescription: String? { AiErrorText.message(for: self) }
}

extension AiHTTPError {
    init(status: Int, body: Data?) {
        let json = body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let reset = (json?["resetsAt"] as? String).flatMap { ISO8601DateFormatter.withFraction.date(from: $0) }
        self.init(status: status, code: json?["error"] as? String, scope: json?["scope"] as? String, resetsAt: reset)
    }
}

extension ISO8601DateFormatter {
    nonisolated(unsafe) static let withFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
}

/// User-facing text for AI failures: specific enough to act on, never technical.
enum AiErrorText {
    static func message(for error: Error) -> String {
        if let e = error as? AiAuthError { return e.localizedDescription }
        if let e = error as? AiHTTPError {
            if let text = allowanceText(e) { return text }
            switch e.status {
            case 401: return "Your session expired. Sign out and back in, then try again."
            case 429: return "The AI usage limit is used up for now (Gemini quota). Try again later."
            case 502, 504: return "The AI model is busy right now (\(e.status)). Try again in a moment."
            case 503: return "AI isn't configured on the server yet (503)."
            case 422: return "The AI returned something unusable. Try rephrasing."
            default: return "The AI service returned an error (\(e.status))."
            }
        }
        if let e = error as? URLError {
            switch e.code {
            case .timedOut: return "The AI took too long to answer. Try again."
            case .notConnectedToInternet, .networkConnectionLost: return "You're offline. Connect and try again."
            default: return "Couldn't reach the server (\(e.code.rawValue))."
            }
        }
        if error is DecodingError { return "The AI answer couldn't be read. Try again." }
        return "Something went wrong: \(error.localizedDescription)"
    }

    /// D-58 tier and budget limits, in plain words with when they reset.
    static func allowanceText(_ e: AiHTTPError) -> String? {
        let when = e.resetsAt.map { $0.formatted(.dateTime.month(.abbreviated).day()) }
        switch (e.code, e.scope) {
        case ("premium_required", _): return "This is a Premium feature."
        case ("ai_allowance", "week"): return "You've used this week's 3 free AI food logs. Premium removes the weekly limit."
        case ("ai_allowance", _): return "Your free AI program is used. Premium lets you make more."
        case ("ai_budget", "day"): return "You've reached today's AI allowance. It resets tomorrow."
        case ("ai_budget", _): return "You've used this month's AI allowance." + (when.map { " It resets on \($0)." } ?? "")
        case ("ai_paused", _): return "AI features are paused for today. Everything else works as normal."
        default: return nil
        }
    }
}
