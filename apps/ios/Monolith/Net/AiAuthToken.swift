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
/// and attaches `Authorization: Bearer <token>` + `X-Client-Timeout` (M2) to `/v1/ai/*` requests.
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
        request.setValue("\(Int(timeout))", forHTTPHeaderField: "X-Client-Timeout")
        request.timeoutInterval = timeout
        return request
    }

    /// M2: executes an idempotent AI request with 1 automatic jittered retry on 502/503 or a dropped
    /// connection; never retries 4xx, cancellation, or a timeout (504 / client timeout). A timeout already
    /// used the whole budget, so retrying would double the wait and the AI spend; the user gets a Retry button.
    static func performWithRetry(
        request: URLRequest,
        session: URLSession = .shared,
        maxRetries: Int = 1
    ) async throws -> (Data, HTTPURLResponse) {
        var attempt = 0
        while true {
            try Task.checkCancellation()
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                if attempt < maxRetries, [502, 503].contains(http.statusCode) {
                    attempt += 1
                    try await sleepWithJitter(attempt: attempt)
                    continue
                }
                return (data, http)
            } catch is CancellationError {
                throw CancellationError()
            } catch let urlErr as URLError where urlErr.code == .cancelled {
                throw CancellationError()
            } catch let urlErr as URLError where attempt < maxRetries && isTransient(urlErr) {
                attempt += 1
                try await sleepWithJitter(attempt: attempt)
            }
        }
    }

    private static func isTransient(_ err: URLError) -> Bool {
        [.networkConnectionLost, .cannotConnectToHost, .dnsLookupFailed].contains(err.code)
    }

    private static func sleepWithJitter(attempt: Int) async throws {
        let baseNs = UInt64(600_000_000 * attempt)
        let jitterNs = UInt64.random(in: 0...400_000_000)
        try await Task.sleep(nanoseconds: baseNs + jitterNs)
    }
}

/// Non-200 from an AI route, with status, retryAfterS, and requestId (M2).
struct AiHTTPError: LocalizedError, Equatable {
    let status: Int
    var code: String? = nil
    var scope: String? = nil
    var resetsAt: Date? = nil
    var retryAfterS: Int? = nil
    var requestId: String? = nil
    var errorDescription: String? { AiErrorText.message(for: self) }
}

extension AiHTTPError {
    init(status: Int, body: Data?) {
        let json = body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let reset = (json?["resetsAt"] as? String).flatMap { ISO8601DateFormatter.withFraction.date(from: $0) }
        self.init(
            status: status,
            code: json?["error"] as? String,
            scope: json?["scope"] as? String,
            resetsAt: reset,
            retryAfterS: json?["retryAfterS"] as? Int,
            requestId: json?["requestId"] as? String
        )
    }
}

extension ISO8601DateFormatter {
    nonisolated(unsafe) static let withFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
}

/// User-facing text for AI failures: specific enough to act on, never vague "unreachable" (M2).
enum AiErrorText {
    static func message(for error: Error) -> String {
        if let e = error as? AiAuthError { return e.localizedDescription }
        if let e = error as? AiHTTPError {
            if let text = allowanceText(e) { return text }
            if e.code == "ai_unconfigured" { return "AI isn't configured on the server yet (503)." }
            let retryHint = e.retryAfterS.map { " Try again in about \($0)s." } ?? " Try again in a moment."
            switch e.status {
            case 401: return "Your session expired. Sign out and back in, then try again."
            case 429: return "AI usage limit reached for now. Try again later."
            case 503: return "AI is overloaded right now.\(retryHint)"
            case 504: return "The AI model timed out before finishing.\(retryHint)"
            case 502: return "The AI service had a temporary hiccup.\(retryHint)"
            case 422: return "The AI returned an unusable response. Try rephrasing."
            default: return "The AI service returned an error (\(e.status))."
            }
        }
        if let e = error as? URLError {
            switch e.code {
            case .timedOut: return "The request timed out. Try again or enter details manually."
            case .notConnectedToInternet, .networkConnectionLost: return "You're offline. Reconnect and try again."
            default: return "Network error (\(e.code.rawValue)). Check your connection and try again."
            }
        }
        if error is DecodingError { return "The AI answer couldn't be read. Try again." }
        return "Something went wrong: \(error.localizedDescription)"
    }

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
