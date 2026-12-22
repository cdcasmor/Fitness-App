import Foundation

/// Calls Worker `POST /v1/ai/insights` (F-20) with Supabase Bearer auth (SEC1).
/// Every number comes from logged data; Gemini supplies narrative copy only.
struct AiInsightsClient: Sendable {
    let baseURL: URL
    let tokenProvider: @Sendable () -> String?

    init(
        baseURL: URL = NsodClient.baseURL,
        tokenProvider: @escaping @Sendable () -> String? = AiAuthToken.loadAccessToken
    ) {
        self.baseURL = baseURL
        self.tokenProvider = tokenProvider
    }

    struct Request: Codable, Sendable {
        let weekLabel: String
        let sessionsCompleted: Int
        let sessionsPlanned: Int
        let totalVolumeKg: Double
        let priorVolumeKg: Double
        let averageRpe: Double?
        let nutritionOnTargetDays: Int
        let nutritionLoggedDays: Int
        let avgKcal: Double
        let kcalTarget: Double
        let avgProteinG: Double
        let proteinTargetG: Double
        let prs: [WeeklyInsightsMetrics.PrEntry]
        let hardSets: Int
        let priorHardSets: Int?
        let liftsImproved: Int
        let liftsCompared: Int

        init(from snapshot: WeeklyInsightsMetrics.Snapshot) {
            // The coach must know the week isn't over, or 2 of 6 on a Tuesday reads as falling behind.
            self.weekLabel = snapshot.inProgress ? "\(snapshot.weekLabel) (in progress, day \(snapshot.days) of 7)" : snapshot.weekLabel
            self.sessionsCompleted = snapshot.sessionsCompleted
            self.sessionsPlanned = snapshot.sessionsPlanned
            self.totalVolumeKg = snapshot.totalVolumeKg
            self.priorVolumeKg = snapshot.priorVolumeKg
            self.averageRpe = snapshot.averageRpe
            self.nutritionOnTargetDays = snapshot.nutritionOnTargetDays
            self.nutritionLoggedDays = snapshot.nutritionLoggedDays
            self.avgKcal = snapshot.avgKcal
            self.kcalTarget = snapshot.kcalTarget
            self.avgProteinG = snapshot.avgProteinG
            self.proteinTargetG = snapshot.proteinTargetG
            self.prs = snapshot.prs
            self.hardSets = snapshot.hardSets
            self.priorHardSets = snapshot.priorHardSets
            self.liftsImproved = snapshot.liftsImproved
            self.liftsCompared = snapshot.liftsCompared
        }
    }

    struct Narrative: Codable, Equatable, Sendable {
        let headline: String
        let summary: String
        let highlights: [String]
        let focusNextWeek: String
    }

    struct MetricsPayload: Codable, Equatable, Sendable {
        let sessionsCompleted: Int
        let sessionsPlanned: Int
        let adherencePct: Int
        let totalVolumeKg: Double
        let volumeDeltaPct: Double?
        let averageRpe: Double?
        let nutritionOnTargetDays: Int
        let nutritionLoggedDays: Int
        let nutritionConsistencyPct: Int
        let prs: [WeeklyInsightsMetrics.PrEntry]
    }

    struct Response: Codable, Equatable, Sendable {
        let weekLabel: String
        let metrics: MetricsPayload
        let narrative: Narrative
    }

    func fetchInsights(snapshot: WeeklyInsightsMetrics.Snapshot) async throws -> Response {
        await AiAuthToken.refreshIfNeeded()
        var req = try AiAuthToken.authorizedRequest(
            url: baseURL.appendingPathComponent("v1/ai/insights"),
            timeout: 60,
            tokenProvider: tokenProvider
        )
        req.httpBody = try JSONEncoder().encode(Request(from: snapshot))
        let (data, http) = try await AiAuthToken.performWithRetry(request: req)
        let status = http.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else { throw AiHTTPError(status: status, body: data) }
        return try JSONDecoder().decode(Response.self, from: data)
    }
}
