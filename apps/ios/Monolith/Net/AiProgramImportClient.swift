import Foundation

protocol AiProgramImportServicing: Sendable {
    func parse(request: AiProgramImportClient.Request) async throws -> AiProgramImportClient.Response
}

/// P1 (F-21): Calls Worker `POST /v1/ai/program-import`.
/// Gemini parses structure and exercise IDs only; Worker NSOD computes every training number.
/// Never auto-saves — caller renders a confirmation view and saves only on explicit user confirmation.
struct AiProgramImportClient: AiProgramImportServicing, Sendable {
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
        let text: String?
        let mediaBase64: String?
        let mimeType: String?
        let goal: String
        let experience: String
        let equipment: [String]
        /// D-61: library version this app knows.
        var catalogVersion: Int? = ExerciseCatalog.version
    }

    struct ExerciseSlot: Codable, Equatable, Sendable {
        let order: Int
        let block: Int
        let rawName: String
        let exerciseId: String
        let matchedFromCatalog: Bool
        let alternatives: [String]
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

    struct Response: Codable, Equatable, Sendable {
        let split: String
        let periodization: String
        let weeks: Int
        let rationale: String
        let unresolvedCount: Int
        let sessions: [Session]
    }

    struct EditableSlot: Identifiable, Equatable, Sendable {
        let id: String
        let order: Int
        let block: Int
        let rawName: String
        var exerciseId: String
        let matchedFromCatalog: Bool
        var confirmed: Bool
        let alternatives: [String]
        let sets: Int
        let repMin: Int
        let repMax: Int
        let repsTarget: Int
        let loadKg: Double
        let rpeTarget: Double
        let reason: String
    }

    struct EditableSession: Identifiable, Equatable, Sendable {
        let id: Int
        let sessionIndex: Int
        let label: String
        var exercises: [EditableSlot]
    }

    struct EditableImport: Equatable, Sendable {
        let split: String
        let periodization: String
        let rationale: String
        var sessions: [EditableSession]

        var unconfirmedCount: Int {
            sessions.flatMap(\.exercises).filter { !$0.confirmed }.count
        }

        init(from response: Response) {
            self.split = response.split
            self.periodization = response.periodization
            self.rationale = response.rationale
            self.sessions = response.sessions.map { s in
                EditableSession(
                    id: s.sessionIndex,
                    sessionIndex: s.sessionIndex,
                    label: s.label,
                    exercises: s.exercises.map { ex in
                        EditableSlot(
                            id: "\(s.sessionIndex)-\(ex.order)",
                            order: ex.order,
                            block: ex.block,
                            rawName: ex.rawName,
                            exerciseId: ex.exerciseId,
                            matchedFromCatalog: ex.matchedFromCatalog,
                            confirmed: ex.matchedFromCatalog,
                            alternatives: ex.alternatives,
                            sets: ex.sets,
                            repMin: ex.repMin,
                            repMax: ex.repMax,
                            repsTarget: ex.repsTarget,
                            loadKg: ex.loadKg,
                            rpeTarget: ex.rpeTarget,
                            reason: ex.reason
                        )
                    }
                )
            }
        }
    }

    func parse(request: Request) async throws -> Response {
        await AiAuthToken.refreshIfNeeded()
        var urlReq = try AiAuthToken.authorizedRequest(
            url: baseURL.appendingPathComponent("v1/ai/program-import"),
            timeout: 100,
            tokenProvider: tokenProvider
        )
        urlReq.httpBody = try JSONEncoder().encode(request)
        let (data, resp) = try await URLSession.shared.data(for: urlReq)
        let status = (resp as? HTTPURLResponse)?.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else { throw AiHTTPError(status: status ?? 0, body: data) }
        return try JSONDecoder().decode(Response.self, from: data)
    }

    /// Converts a user-confirmed `EditableImport` into a 6-week `TrainingProgram`
    /// (Weeks 1–5 with NSOD starting targets, Week 6 deload at ~60% sets / -10% load).
    static func buildSixWeekProgram(from confirmed: EditableImport, goal: Goal) -> TrainingProgram {
        let daysCount = max(1, confirmed.sessions.count)
        let program = TrainingProgram(
            name: confirmed.split.uppercased(),
            goal: goal,
            daysPerWeek: daysCount
        )
        for weekNumber in 1...ProgramTemplate.totalWeeks {
            let isDeload = weekNumber == ProgramTemplate.totalWeeks
            let week = ProgramWeek(weekNumber: weekNumber, isDeload: isDeload)
            week.program = program
            for session in confirmed.sessions {
                let day = ProgramDay(sessionIndex: session.sessionIndex, label: session.label)
                day.week = week
                var built: [PlannedExercise] = []
                for slot in session.exercises where ExerciseCatalog.exercise(slot.exerciseId) != nil {
                    let sets = isDeload ? max(1, Int((Double(slot.sets) * 0.6).rounded())) : slot.sets
                    let load = isDeload ? max(0, ((slot.loadKg * 0.9) / 2.5).rounded() * 2.5) : slot.loadKg
                    let rpe = isDeload ? min(slot.rpeTarget, 7.0) : slot.rpeTarget
                    let planned = PlannedExercise(
                        weekNumber: weekNumber,
                        sessionIndex: session.sessionIndex,
                        order: slot.order,
                        block: slot.block,
                        exerciseId: slot.exerciseId,
                        sets: sets,
                        repMin: slot.repMin,
                        repMax: slot.repMax,
                        rpeTarget: rpe
                    )
                    planned.repsTarget = slot.repsTarget
                    planned.loadKg = load
                    planned.reason = isDeload ? "Week 6 scheduled deload (-10% load, reduced sets)." : slot.reason
                    planned.syncPlannedSets()
                    planned.day = day
                    built.append(planned)
                }
                day.exercises = built
                week.days.append(day)
            }
            program.weeks.append(week)
        }
        return program
    }
}
