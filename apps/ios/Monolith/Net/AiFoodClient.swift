import Foundation

/// Calls Worker `POST /v1/ai/food` (A3/F-13). Always returns an editable draft — never auto-logs.
struct AiFoodClient: Sendable {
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
        let signedImageUrl: String?
        let units: String
    }

    struct AnalyzedItem: Codable, Equatable, Identifiable, Sendable {
        var id: String { "\(name)-\(Int(grams))-\(kcal)" }
        var name: String
        var grams: Double
        var kcal: Int
        var protein: Double
        var carbs: Double
        var fat: Double
    }

    struct AnalysisResponse: Codable, Equatable, Sendable {
        let items: [AnalyzedItem]
        let kcal: Int
        let protein: Double
        let carbs: Double
        let fat: Double
        let confidence: Double
        let questions: [String]
    }

    /// Editable meal confirmation state before the user taps Confirm & Log.
    struct EditableDraft: Equatable, Sendable {
        var title: String
        var items: [AnalyzedItem]
        var confidence: Double
        var questions: [String]

        init(from response: AnalysisResponse) {
            self.items = response.items
            self.title = response.items.map(\.name).prefix(2).joined(separator: " + ")
            self.confidence = response.confidence
            self.questions = response.questions
        }

        var totalKcal: Int { items.reduce(0) { $0 + max(0, $1.kcal) } }
        var totalProtein: Double { items.reduce(0) { $0 + max(0, $1.protein) } }
        var totalCarbs: Double { items.reduce(0) { $0 + max(0, $1.carbs) } }
        var totalFat: Double { items.reduce(0) { $0 + max(0, $1.fat) } }

        /// −25% / +25% on one item: grams and macros scale together.
        mutating func scale(item index: Int, by factor: Double) {
            guard items.indices.contains(index) else { return }
            var it = items[index]
            it.grams = max(5, (it.grams * factor).rounded())
            it.kcal = max(1, Int((Double(it.kcal) * factor).rounded()))
            it.protein = (it.protein * factor * 10).rounded() / 10
            it.carbs = (it.carbs * factor * 10).rounded() / 10
            it.fat = (it.fat * factor * 10).rounded() / 10
            items[index] = it
        }

        func makeConfirmedEntry(at date: Date = .now) -> FoodEntry {
            let label = title.trimmingCharacters(in: .whitespacesAndNewlines)
            let entry = FoodEntry(
                name: label.isEmpty ? "AI Meal" : label,
                kcal: totalKcal,
                proteinG: totalProtein,
                carbsG: totalCarbs,
                fatG: totalFat,
                at: date
            )
            entry.items = items.map {
                FoodItemLine(name: $0.name, grams: $0.grams, kcal: $0.kcal, protein: $0.protein, carbs: $0.carbs, fat: $0.fat)
            }
            return entry
        }
    }

    func analyze(text: String?, signedImageUrl: URL? = nil, units: Units = .metric) async throws -> AnalysisResponse {
        await AiAuthToken.refreshIfNeeded()
        var urlReq = try AiAuthToken.authorizedRequest(
            url: baseURL.appendingPathComponent("v1/ai/food"),
            timeout: 60,
            tokenProvider: tokenProvider
        )
        urlReq.httpBody = try JSONEncoder().encode(
            Request(text: text, signedImageUrl: signedImageUrl?.absoluteString, units: units.rawValue)
        )
        let (data, resp) = try await URLSession.shared.data(for: urlReq)
        let status = (resp as? HTTPURLResponse)?.statusCode
        if status == 401 { throw AiAuthError.signedOut }
        guard status == 200 else {
            throw AiHTTPError(status: status ?? 0, body: data)
        }
        return try JSONDecoder().decode(AnalysisResponse.self, from: data)
    }

    /// Uploads a meal JPEG to private `user_media/<userId>/food/<id>.jpg` and returns a 120s signed URL.
    static func uploadAndSignPhoto(
        jpegData: Data,
        supabaseURL: URL,
        anonKey: String,
        accessToken: String,
        userId: String
    ) async throws -> URL {
        let path = "\(userId)/food/\(UUID().uuidString.lowercased()).jpg"
        var upload = URLRequest(url: supabaseURL.appendingPathComponent("storage/v1/object/user_media/\(path)"))
        upload.httpMethod = "POST"
        upload.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        upload.setValue(anonKey, forHTTPHeaderField: "apikey")
        upload.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        upload.httpBody = jpegData
        let (_, upResp) = try await URLSession.shared.data(for: upload)
        guard (upResp as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) == true else {
            throw URLError(.cannotWriteToFile)
        }

        var signReq = URLRequest(url: supabaseURL.appendingPathComponent("storage/v1/object/sign/user_media/\(path)"))
        signReq.httpMethod = "POST"
        signReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
        signReq.setValue(anonKey, forHTTPHeaderField: "apikey")
        signReq.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        signReq.httpBody = try JSONEncoder().encode(["expiresIn": 120])
        let (signData, signResp) = try await URLSession.shared.data(for: signReq)
        guard (signResp as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        struct SignOut: Decodable { let signedURL: String }
        let signed = try JSONDecoder().decode(SignOut.self, from: signData)
        guard let full = URL(string: "storage/v1\(signed.signedURL)", relativeTo: supabaseURL)?.absoluteURL else {
            throw URLError(.badURL)
        }
        return full
    }
}
