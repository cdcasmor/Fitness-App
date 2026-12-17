import Foundation

/// Abstraction over NSOD progression endpoint so unit tests can inject a stubbed client.
protocol NsodServicing: Sendable {
    func next(context: NsodClient.Context, items: [NsodClient.Last]) async throws -> [NsodClient.Target]
}

/// Calls the Worker's NSOD endpoint (POST /v1/nsod/next). The app never computes targets itself (D-04).
struct NsodClient: NsodServicing, Sendable {
    static let baseURL = URL(string: "https://monolith-api-staging.monolith-telemetry.workers.dev")!

    struct Last: Codable, Sendable {
        let exerciseId: String
        let sets: Int
        let reps: Int
        let loadKg: Double
        let avgRpe: Double
        let repMin: Int
        let repMax: Int
        let rpeTarget: Double
        let block: Int
        let equipment: String
    }

    struct Context: Codable, Sendable {
        let experience: String
        let weekInMeso: Int
        let isDeloadWeek: Bool
        let prevTooHard: Bool
    }

    struct Target: Codable, Sendable {
        let exerciseId: String
        let sets: Int
        let repsTarget: Int
        let loadKg: Double
        let rpeTarget: Double
        let isDeload: Bool
        let rule: String
        let reason: String
    }

    private struct Request: Codable { let context: Context; let items: [Last] }
    private struct Response: Codable { let targets: [Target] }

    /// One call per context (prevTooHard differs per exercise, so callers group by it).
    func next(context: Context, items: [Last]) async throws -> [Target] {
        var req = URLRequest(url: Self.baseURL.appendingPathComponent("v1/nsod/next"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 10
        req.httpBody = try JSONEncoder().encode(Request(context: context, items: items))
        // W3.1: send the session token (the server will require it in a later release).
        await AiAuthToken.refreshIfNeeded()
        if let token = AiAuthToken.loadAccessToken() {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Response.self, from: data).targets
    }
}
