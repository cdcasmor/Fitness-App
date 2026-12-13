import Foundation

/// Calls Worker `GET /v1/food/search?q=` and `GET /v1/food/barcode/:code` (N1).
/// Requires Supabase Bearer auth (`requireUser`); callers fall back to `FoodCatalog` offline/signed out.
struct FoodDatabaseClient: Sendable {
    let baseURL: URL
    let tokenProvider: @Sendable () -> String?

    init(
        baseURL: URL = NsodClient.baseURL,
        tokenProvider: @escaping @Sendable () -> String? = AiAuthToken.loadAccessToken
    ) {
        self.baseURL = baseURL
        self.tokenProvider = tokenProvider
    }

    struct NormalizedItem: Codable, Equatable, Sendable {
        let id: String
        let source: String
        let barcode: String?
        let name: String
        let brand: String?
        let servingLabel: String
        let servingGrams: Double
        let kcalPer100g: Double
        let proteinPer100g: Double
        let carbsPer100g: Double
        let fatPer100g: Double

        var asFoodItem: FoodItem {
            let displayName = brand.map { "\($0) — \(name)" } ?? name
            let sourceLabel = source == "fdc" ? "USDA" : "Open Food Facts"
            return FoodItem(
                id: id,
                name: displayName,
                servingLabel: servingLabel,
                kcal: Int(kcalPer100g.rounded()),
                proteinG: proteinPer100g,
                carbsG: carbsPer100g,
                fatG: fatPer100g,
                category: sourceLabel
            )
        }
    }

    struct SearchResponse: Codable, Equatable, Sendable {
        let query: String
        let provider: String
        let items: [NormalizedItem]
    }

    struct BarcodeResponse: Codable, Equatable, Sendable {
        let barcode: String
        let found: Bool
        let item: NormalizedItem?
    }

    func search(query: String) async throws -> [FoodItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        var comps = URLComponents(url: baseURL.appendingPathComponent("v1/food/search"), resolvingAgainstBaseURL: false)
        comps?.queryItems = [URLQueryItem(name: "q", value: trimmed)]
        guard let url = comps?.url else { throw URLError(.badURL) }

        let req = try AiAuthToken.authorizedRequest(url: url, method: "GET", timeout: 15, tokenProvider: tokenProvider)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(SearchResponse.self, from: data).items.map(\.asFoodItem)
    }

    func lookupBarcode(_ code: String) async throws -> FoodItem? {
        let digits = code.filter(\.isNumber)
        guard digits.count >= 6 else { throw URLError(.badURL) }
        let url = baseURL.appendingPathComponent("v1/food/barcode/\(digits)")
        let req = try AiAuthToken.authorizedRequest(url: url, method: "GET", timeout: 15, tokenProvider: tokenProvider)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(BarcodeResponse.self, from: data).item?.asFoodItem
    }
}
