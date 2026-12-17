import Foundation

/// Calls Worker `POST /v1/ai/bodycomp` and `POST /v1/ai/scan-extract` (A4/F-14).
struct AiBodyCompClient: Sendable {
    let baseURL: URL
    let tokenProvider: @Sendable () -> String?

    init(
        baseURL: URL = NsodClient.baseURL,
        tokenProvider: @escaping @Sendable () -> String? = AiAuthToken.loadAccessToken
    ) {
        self.baseURL = baseURL
        self.tokenProvider = tokenProvider
    }

    struct HistoryPoint: Codable, Sendable {
        let date: String
        let bfPct: Double
        let isScanAnchor: Bool
    }

    struct PhotoRequest: Codable, Sendable {
        let frontSignedUrl: String
        let sideSignedUrl: String
        let backSignedUrl: String
        let baselineBfPct: Double?
        let weightChange14dKg: Double
        let history: [HistoryPoint]
    }

    struct PhotoResponse: Codable, Equatable, Sendable {
        let rawBfPct: Double
        let cappedBfPct: Double
        let smoothedBfPct: Double
        let confidenceScore: Double
        let notes: String
        let clampedToCap: Bool
    }

    struct ScanRequest: Codable, Sendable {
        let signedImageUrl: String
        let modality: String
    }

    struct ScanResponse: Codable, Equatable, Sendable {
        let modality: String
        let weightKg: Double?
        let bodyFatPct: Double?
        let skeletalMuscleMassKg: Double?
        let leanBodyMassKg: Double?
        let visceralFatLevel: Double?
        let confidenceScore: Double
        let notes: String
    }

    func estimateFromPhotos(_ request: PhotoRequest) async throws -> PhotoResponse {
        await AiAuthToken.refreshIfNeeded()
        var req = try AiAuthToken.authorizedRequest(
            url: baseURL.appendingPathComponent("v1/ai/bodycomp"),
            timeout: 60,
            tokenProvider: tokenProvider
        )
        req.httpBody = try JSONEncoder().encode(request)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else { throw AiHTTPError(status: status ?? 0, body: data) }
        return try JSONDecoder().decode(PhotoResponse.self, from: data)
    }

    func extractScan(_ request: ScanRequest) async throws -> ScanResponse {
        await AiAuthToken.refreshIfNeeded()
        var req = try AiAuthToken.authorizedRequest(
            url: baseURL.appendingPathComponent("v1/ai/scan-extract"),
            timeout: 60,
            tokenProvider: tokenProvider
        )
        req.httpBody = try JSONEncoder().encode(request)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else { throw AiHTTPError(status: status ?? 0, body: data) }
        return try JSONDecoder().decode(ScanResponse.self, from: data)
    }
}
