import Foundation

/// Calls Worker `POST /v1/ai/refine` (A2/F-11) and applies user-confirmed diffs to `PlannedExercise`.
struct AiRefineClient: Sendable {
    let baseURL: URL

    init(baseURL: URL = NsodClient.baseURL) {
        self.baseURL = baseURL
    }

    struct Slot: Codable, Sendable {
        let sessionIndex: Int
        let order: Int
        let block: Int
        let exerciseId: String
        let sets: Int
        let loadKg: Double
        let equipment: String
    }

    struct Request: Codable, Sendable {
        let text: String
        let slots: [Slot]
        let ownedEquipment: [String]
        let recentAvgRpe: Double?
    }

    struct DiffItem: Codable, Equatable, Identifiable, Sendable {
        var id: String { "\(sessionIndex)-\(order)-\(newExerciseId)" }
        let sessionIndex: Int
        let order: Int
        let exerciseId: String
        let newExerciseId: String
        let setsBefore: Int
        let setsAfter: Int
        let loadBeforeKg: Double
        let loadAfterKg: Double
        let summary: String
    }

    struct Response: Codable, Equatable, Sendable {
        let status: String
        let safetyNotice: String?
        let clarifyingChips: [String]
        let diffs: [DiffItem]
    }

    func refine(request: Request) async throws -> Response {
        var urlReq = URLRequest(url: baseURL.appendingPathComponent("v1/ai/refine"))
        urlReq.httpMethod = "POST"
        urlReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlReq.timeoutInterval = 20
        urlReq.httpBody = try JSONEncoder().encode(request)
        let (data, resp) = try await URLSession.shared.data(for: urlReq)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(Response.self, from: data)
    }

    /// Applies user-confirmed diffs onto local SwiftData `PlannedExercise` rows.
    @MainActor
    static func apply(diffs: [DiffItem], to planned: [PlannedExercise]) -> Int {
        var applied = 0
        for diff in diffs {
            let matches = planned.filter { $0.sessionIndex == diff.sessionIndex && $0.order == diff.order }
            for slot in matches {
                slot.exerciseId = diff.newExerciseId
                slot.sets = diff.setsAfter
                slot.loadKg = diff.loadAfterKg
                slot.reason = diff.summary
                applied += 1
            }
        }
        return applied
    }
}
