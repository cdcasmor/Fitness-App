import Foundation

/// Injectable HTTP transport so AuthClient & SyncService tests stub network responses cleanly.
protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

struct URLSessionTransport: HTTPTransport, Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }
}

/// Supabase Auth REST client: Email OTP, Google OAuth, Apple ID token, token refresh, sign-out,
/// and Worker-backed account deletion (`DELETE /v1/account`).
struct AuthClient: Sendable {
    let config: SupabaseConfig
    let apiBaseURL: URL
    let transport: any HTTPTransport

    init(config: SupabaseConfig = .current, apiBaseURL: URL = NsodClient.baseURL,
         transport: any HTTPTransport = URLSessionTransport()) {
        self.config = config
        self.apiBaseURL = apiBaseURL
        self.transport = transport
    }

    private struct OtpRequest: Encodable { let email: String; let create_user: Bool }
    private struct VerifyRequest: Encodable { let email: String; let token: String; let type: String }
    private struct IdTokenRequest: Encodable { let provider: String; let id_token: String; let nonce: String }
    private struct RefreshRequest: Encodable { let refresh_token: String }
    private struct UserMetadata: Decodable {
        let full_name: String?; let name: String?; let avatar_url: String?; let picture: String?
        var resolvedName: String? { full_name ?? name }; var resolvedAvatar: String? { avatar_url ?? picture }
    }
    private struct UserResponse: Decodable { let id: String; let email: String?; let user_metadata: UserMetadata? }

    private struct AuthResponse: Decodable {
        struct User: Decodable { let id: String; let email: String?; let user_metadata: UserMetadata? }
        let access_token: String
        let refresh_token: String?
        let expires_in: Int?
        let user: User
    }

    func sendEmailCode(email: String) async throws { try await signInWithOtp(email: email) }

    func signInWithOtp(email: String) async throws {
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard Self.isValidEmail(normalized) else { throw AuthError.invalidEmail }
        let req = try supabaseRequest(path: "auth/v1/otp", method: "POST",
                                      body: OtpRequest(email: normalized, create_user: true))
        let (_, resp) = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode) else {
            throw resp.statusCode == 429 ? AuthError.rateLimited : AuthError.serverError(resp.statusCode)
        }
    }

    func verifyEmailCode(email: String, code: String) async throws -> AuthSession {
        try await verifyOtp(email: email, code: code)
    }

    func verifyOtp(email: String, code: String) async throws -> AuthSession {
        let normalized = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let digits = String(code.filter(\.isNumber).prefix(6))
        guard Self.isValidEmail(normalized) else { throw AuthError.invalidEmail }
        guard digits.count == 6 else { throw AuthError.invalidOrExpiredCode }
        let req = try supabaseRequest(path: "auth/v1/verify", method: "POST",
                                      body: VerifyRequest(email: normalized, token: digits, type: "email"))
        let (data, resp) = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode) else {
            if resp.statusCode == 429 { throw AuthError.rateLimited }
            if [400, 401, 403].contains(resp.statusCode) { throw AuthError.invalidOrExpiredCode }
            throw AuthError.serverError(resp.statusCode)
        }
        return try decodeSession(from: data)
    }

    /// Refreshes an expired or expiring Supabase session using its refresh token (U1).
    func refreshSession(refreshToken: String) async throws -> AuthSession {
        guard !refreshToken.isEmpty else { throw AuthError.revokedRefreshToken }
        let req = try supabaseRequest(path: "auth/v1/token?grant_type=refresh_token", method: "POST",
                                      body: RefreshRequest(refresh_token: refreshToken))
        let (data, resp) = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode) else {
            if [400, 401, 403].contains(resp.statusCode) { throw AuthError.revokedRefreshToken }
            throw AuthError.serverError(resp.statusCode)
        }
        var refreshed = try decodeSession(from: data)
        if refreshed.refreshToken.isEmpty { refreshed.refreshToken = refreshToken }
        return refreshed
    }

    static func isValidEmail(_ email: String) -> Bool {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = clean.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, parts[1].contains("."),
              !parts[1].hasPrefix("."), !parts[1].hasSuffix("."), !clean.contains(" ") else {
            return false
        }
        return parts[1].split(separator: ".", omittingEmptySubsequences: false).allSatisfy { !$0.isEmpty }
    }

    func googleOAuthURL() throws -> URL {
        guard let base = config.url, config.isConfigured else { throw AuthError.notConfigured }
        var comps = URLComponents(url: base.appendingPathComponent("auth/v1/authorize"), resolvingAgainstBaseURL: false)
        comps?.queryItems = [
            URLQueryItem(name: "provider", value: "google"),
            URLQueryItem(name: "redirect_to", value: SupabaseConfig.oauthRedirectURL.absoluteString)
        ]
        guard let url = comps?.url else { throw AuthError.notConfigured }
        return url
    }

    func completeOAuthCallback(url: URL) async throws -> AuthSession {
        let fragment = url.fragment ?? url.query ?? ""
        var params: [String: String] = [:]
        for pair in fragment.split(separator: "&") {
            let kv = pair.split(separator: "=", maxSplits: 1)
            if kv.count == 2 {
                params[String(kv[0])] = String(kv[1]).removingPercentEncoding ?? String(kv[1])
            }
        }
        guard let accessToken = params["access_token"], !accessToken.isEmpty else { throw AuthError.invalidCallback }
        let user = try await fetchUser(accessToken: accessToken)
        let expiresIn = Int(params["expires_in"] ?? "")
        return AuthSession(
            accessToken: accessToken, refreshToken: params["refresh_token"] ?? "",
            userId: user.id, email: user.email ?? "",
            expiresAt: expiresIn.map { Date().addingTimeInterval(TimeInterval($0)) },
            fullName: user.user_metadata?.resolvedName, avatarURL: user.user_metadata?.resolvedAvatar
        )
    }

    func signInWithApple(idToken: String, nonce: String) async throws -> AuthSession {
        let req = try supabaseRequest(path: "auth/v1/token?grant_type=id_token", method: "POST",
                                      body: IdTokenRequest(provider: "apple", id_token: idToken, nonce: nonce))
        let (data, resp) = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode) else { throw AuthError.serverError(resp.statusCode) }
        return try decodeSession(from: data)
    }

    func signOut(accessToken: String) async {
        guard let base = config.url, let anonKey = config.anonKey else { return }
        var req = URLRequest(url: base.appendingPathComponent("auth/v1/logout"))
        req.httpMethod = "POST"
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        _ = try? await transport.send(req)
    }

    func deleteAccount(accessToken: String) async throws {
        var req = URLRequest(url: apiBaseURL.appendingPathComponent("v1/account"))
        req.httpMethod = "DELETE"
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 15
        let (_, resp) = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode) else { throw AuthError.serverError(resp.statusCode) }
    }

    private func fetchUser(accessToken: String) async throws -> UserResponse {
        guard let base = config.url, let anonKey = config.anonKey else { throw AuthError.notConfigured }
        var req = URLRequest(url: base.appendingPathComponent("auth/v1/user"))
        req.httpMethod = "GET"
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, resp) = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode) else { throw AuthError.serverError(resp.statusCode) }
        return try JSONDecoder().decode(UserResponse.self, from: data)
    }

    private func supabaseRequest<Body: Encodable>(path: String, method: String, body: Body) throws -> URLRequest {
        guard let base = config.url, let anonKey = config.anonKey, config.isConfigured else {
            throw AuthError.notConfigured
        }
        guard let url = URL(string: path, relativeTo: base) else { throw AuthError.notConfigured }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(anonKey, forHTTPHeaderField: "apikey")
        req.timeoutInterval = 15
        req.httpBody = try JSONEncoder().encode(body)
        return req
    }

    private func decodeSession(from data: Data) throws -> AuthSession {
        let decoded = try JSONDecoder().decode(AuthResponse.self, from: data)
        return AuthSession(
            accessToken: decoded.access_token,
            refreshToken: decoded.refresh_token ?? "",
            userId: decoded.user.id,
            email: decoded.user.email ?? "",
            expiresAt: decoded.expires_in.map { Date().addingTimeInterval(TimeInterval($0)) },
            fullName: decoded.user.user_metadata?.resolvedName,
            avatarURL: decoded.user.user_metadata?.resolvedAvatar
        )
    }
}
