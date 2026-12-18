import Foundation

/// The account's tier (D-58), as GET /v1/me/entitlements reports it.
enum AppTier: String, Codable, Sendable {
    case free, premium, tester
}

/// Reads and caches the tier. Signed-out and local-only users are free; a failed fetch keeps the last known tier.
enum Entitlements {
    static let cacheKey = "monolith.tier.v1"

    static var cached: AppTier {
        UserDefaults.standard.string(forKey: cacheKey).flatMap(AppTier.init(rawValue:)) ?? .free
    }

    private struct Response: Decodable { let tier: AppTier }

    /// Refreshes the cached tier; returns it (the cached one when offline or signed out).
    @discardableResult
    static func refresh(baseURL: URL = NsodClient.baseURL,
                        tokenProvider: @escaping @Sendable () -> String? = AiAuthToken.loadAccessToken) async -> AppTier {
        await AiAuthToken.refreshIfNeeded()
        guard let request = try? AiAuthToken.authorizedRequest(
            url: baseURL.appendingPathComponent("v1/me/entitlements"), method: "GET", timeout: 10,
            tokenProvider: tokenProvider) else {
            UserDefaults.standard.set(AppTier.free.rawValue, forKey: cacheKey) // signed out or local-only
            return .free
        }
        guard let (data, resp) = try? await URLSession.shared.data(for: request),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let tier = try? JSONDecoder().decode(Response.self, from: data).tier else { return cached }
        UserDefaults.standard.set(tier.rawValue, forKey: cacheKey)
        return tier
    }
}
