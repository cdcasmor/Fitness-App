import Foundation

protocol AiProgramServicing: Sendable {
    func generate(request: AiProgramClient.Request) async throws -> AiProgramClient.ProgramResponse
}

/// Calls Worker `POST /v1/ai/program` (A1/F-04). Strictly decodes NSOD-filled program schema.
struct AiProgramClient: AiProgramServicing, Sendable {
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
        let goal: String
        let experience: String
        let daysPerWeek: Int
        let equipment: [String]
        let sessionLengthMin: Int
        let limitations: String?
        var customGoal: String?
        var bodyGoal: String?
        var weeklyRatePctBw: Double?
        var activityJob: String?
        var dailySteps: Int?
        var ageYears: Int?
        var sex: String?
        /// D-61: library version this app knows, so the AI only proposes exercises it can show.
        var catalogVersion: Int? = ExerciseCatalog.version
    }

    struct ExerciseSlot: Codable, Equatable, Sendable {
        let order: Int
        let block: Int
        let exerciseId: String
        let sets: Int
        let repMin: Int
        let repMax: Int
        let repsTarget: Int
        let loadKg: Double
        let rpeTarget: Double
        let reason: String
    }

    struct Session: Codable, Equatable, Sendable {
        let sessionIndex: Int
        let label: String
        let exercises: [ExerciseSlot]
    }

    struct ProgramResponse: Codable, Equatable, Sendable {
        let seed: Int
        let split: String
        let periodization: String
        let weeks: Int
        let rationale: String
        let sessions: [Session]
        /// program.design 3.0.0+; nil from older Workers.
        var splitType: String? = nil
        var whyItFits: [String]? = nil
    }

    func generate(request: Request) async throws -> ProgramResponse {
        await AiAuthToken.refreshIfNeeded()
        var urlReq = try AiAuthToken.authorizedRequest(
            url: baseURL.appendingPathComponent("v1/ai/program"),
            timeout: 100,
            tokenProvider: tokenProvider
        )
        urlReq.httpBody = try JSONEncoder().encode(request)
        let (data, resp) = try await URLSession.shared.data(for: urlReq)
        let status = (resp as? HTTPURLResponse)?.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else {
            throw AiHTTPError(status: status ?? 0, body: data)
        }
        return try JSONDecoder().decode(ProgramResponse.self, from: data)
    }

    /// Converts a validated Worker program into persisted `PlannedExercise` records,
    /// falling back to `ProgramTemplate.build` if empty or offline.
    static func buildPlannedExercises(
        from response: ProgramResponse?,
        owned: Set<Equipment>
    ) -> [PlannedExercise] {
        guard let response, !response.sessions.isEmpty else {
            return ProgramTemplate.build(owned: owned)
        }
        var out: [PlannedExercise] = []
        for session in response.sessions {
            for slot in session.exercises where ExerciseCatalog.exercise(slot.exerciseId) != nil {
                let planned = PlannedExercise(
                    sessionIndex: session.sessionIndex,
                    order: slot.order,
                    block: slot.block,
                    exerciseId: slot.exerciseId,
                    sets: slot.sets,
                    repMin: slot.repMin,
                    repMax: slot.repMax,
                    rpeTarget: slot.rpeTarget
                )
                planned.repsTarget = slot.repsTarget
                planned.loadKg = slot.loadKg
                planned.reason = slot.reason
                out.append(planned)
            }
        }
        return out.isEmpty ? ProgramTemplate.build(owned: owned) : out
    }
}
