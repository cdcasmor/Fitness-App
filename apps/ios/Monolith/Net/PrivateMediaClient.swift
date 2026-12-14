import Foundation
import Security

/// N2: Uploads private photos to Supabase Storage `user_media/<user_id>/...`, writes `media` and
/// `body_comp` rows under RLS, and resolves short-lived signed URLs (never public URLs).
struct PrivateMediaClient: Sendable {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    enum MediaKind: String, Codable, Sendable {
        case bodycompFront = "bodycomp_front"
        case side
        case back
        case scan
        case food
        case goal

        var folder: String {
            switch self {
            case .bodycompFront, .side, .back: "bodycomp"
            case .scan: "scans"
            case .food: "food"
            case .goal: "goal"
            }
        }
    }

    struct Credentials: Sendable {
        let supabaseURL: URL
        let anonKey: String
        let accessToken: String
        let userId: String
    }

    struct UploadReceipt: Equatable, Sendable {
        let storagePath: String
        let signedURL: URL
    }

    struct BodyCompRecord: Codable, Identifiable, Equatable, Sendable {
        let id: String
        let measured_at: String
        let modality: String
        let bf_pct_raw: Double?
        let bf_pct_smoothed: Double?
        let weight_kg: Double?
        let lean_mass_kg: Double?
        let confidence: Double?
        let notes: String?
    }

    struct MediaRecord: Codable, Identifiable, Equatable, Sendable {
        let id: String
        let kind: String
        let storage_path: String
        let body_comp_id: String?
        let created_at: String
    }

    let credentialsProvider: @Sendable () -> Credentials?
    let transport: Transport

    init(
        credentialsProvider: @escaping @Sendable () -> Credentials? = PrivateMediaClient.loadCredentials,
        transport: @escaping Transport = PrivateMediaClient.liveTransport
    ) {
        self.credentialsProvider = credentialsProvider
        self.transport = transport
    }

    static func liveTransport(_ req: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }

    static func loadCredentials() -> Credentials? {
        guard let info = Bundle.main.infoDictionary,
              let rawURL = info["SUPABASE_URL"] as? String,
              let anonKey = info["SUPABASE_ANON_KEY"] as? String,
              !rawURL.contains("your-project-ref"),
              let url = URL(string: rawURL) else { return nil }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.monolith.app.auth",
            kSecAttrAccount as String: "supabase-session",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        struct Stored: Decodable { let accessToken: String; let userId: String }
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let session = try? JSONDecoder().decode(Stored.self, from: data),
              !session.accessToken.isEmpty, !session.userId.isEmpty else { return nil }
        return Credentials(supabaseURL: url, anonKey: anonKey, accessToken: session.accessToken, userId: session.userId)
    }

    /// Uploads JPEG to private `user_media/<userId>/<folder>/<id>.jpg`, inserts `public.media` row,
    /// and returns a 120-second signed URL (never a public URL).
    func uploadPrivatePhoto(jpegData: Data, kind: MediaKind, bodyCompId: String? = nil) async throws -> UploadReceipt {
        guard let creds = credentialsProvider() else { throw AiAuthError.signedOut }
        let path = "\(creds.userId)/\(kind.folder)/\(UUID().uuidString.lowercased()).jpg"

        var uploadReq = URLRequest(url: creds.supabaseURL.appendingPathComponent("storage/v1/object/user_media/\(path)"))
        uploadReq.httpMethod = "POST"
        uploadReq.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        uploadReq.setValue(creds.anonKey, forHTTPHeaderField: "apikey")
        uploadReq.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        uploadReq.httpBody = jpegData
        let (_, upResp) = try await transport(uploadReq)
        guard (200..<300).contains(upResp.statusCode) else { throw URLError(.cannotWriteToFile) }

        struct MediaInsert: Encodable { let kind: String; let storage_path: String; let body_comp_id: String? }
        var rowReq = restRequest(creds: creds, path: "rest/v1/media", method: "POST")
        rowReq.httpBody = try JSONEncoder().encode([MediaInsert(kind: kind.rawValue, storage_path: path, body_comp_id: bodyCompId)])
        let (_, rowResp) = try await transport(rowReq)
        guard (200..<300).contains(rowResp.statusCode) else { throw URLError(.badServerResponse) }

        let signedURL = try await signedPhotoURL(for: path, expiresIn: 120)
        return UploadReceipt(storagePath: path, signedURL: signedURL)
    }

    /// Writes a `public.body_comp` row and returns the persisted record.
    func insertBodyComp(
        modality: String,
        bfRaw: Double?,
        bfSmoothed: Double?,
        weightKg: Double?,
        leanMassKg: Double?,
        confidence: Double?,
        notes: String?
    ) async throws -> BodyCompRecord {
        guard let creds = credentialsProvider() else { throw AiAuthError.signedOut }
        struct InsertRow: Encodable {
            let modality: String; let bf_pct_raw: Double?; let bf_pct_smoothed: Double?
            let weight_kg: Double?; let lean_mass_kg: Double?; let confidence: Double?; let notes: String?
        }
        var req = restRequest(creds: creds, path: "rest/v1/body_comp", method: "POST")
        req.setValue("return=representation", forHTTPHeaderField: "Prefer")
        req.httpBody = try JSONEncoder().encode([InsertRow(
            modality: modality, bf_pct_raw: bfRaw, bf_pct_smoothed: bfSmoothed,
            weight_kg: weightKg, lean_mass_kg: leanMassKg, confidence: confidence, notes: notes
        )])
        let (data, resp) = try await transport(req)
        guard (200..<300).contains(resp.statusCode),
              let first = try JSONDecoder().decode([BodyCompRecord].self, from: data).first else {
            throw URLError(.badServerResponse)
        }
        return first
    }

    func fetchHistory() async throws -> (entries: [BodyCompRecord], media: [MediaRecord]) {
        guard let creds = credentialsProvider() else { throw AiAuthError.signedOut }
        let bcReq = restRequest(creds: creds, path: "rest/v1/body_comp", query: "order=measured_at.desc", method: "GET")
        let mediaReq = restRequest(creds: creds, path: "rest/v1/media", query: "order=created_at.desc", method: "GET")
        async let bcRes = transport(bcReq)
        async let mRes = transport(mediaReq)
        let ((bcData, bcResp), (mData, mResp)) = try await (bcRes, mRes)
        guard bcResp.statusCode == 200, mResp.statusCode == 200 else { throw URLError(.badServerResponse) }
        return (
            try JSONDecoder().decode([BodyCompRecord].self, from: bcData),
            try JSONDecoder().decode([MediaRecord].self, from: mData)
        )
    }

    /// Mints a short-lived signed URL for a private `user_media` object (never `/object/public/`).
    func signedPhotoURL(for storagePath: String, expiresIn: Int = 120) async throws -> URL {
        guard let creds = credentialsProvider() else { throw AiAuthError.signedOut }
        var req = URLRequest(url: creds.supabaseURL.appendingPathComponent("storage/v1/object/sign/user_media/\(storagePath)"))
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(creds.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        req.httpBody = try JSONEncoder().encode(["expiresIn": expiresIn])
        let (data, resp) = try await transport(req)
        guard resp.statusCode == 200 else { throw URLError(.badServerResponse) }
        struct SignReply: Decodable { let signedURL: String }
        let reply = try JSONDecoder().decode(SignReply.self, from: data)
        let suffix = reply.signedURL.hasPrefix("/") ? "storage/v1\(reply.signedURL)" : "storage/v1/\(reply.signedURL)"
        guard let full = URL(string: suffix, relativeTo: creds.supabaseURL)?.absoluteURL else { throw URLError(.badURL) }
        return full
    }

    private func restRequest(creds: Credentials, path: String, query: String? = nil, method: String) -> URLRequest {
        var comps = URLComponents(url: creds.supabaseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        comps?.percentEncodedQuery = query
        var req = URLRequest(url: comps?.url ?? creds.supabaseURL.appendingPathComponent(path))
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(creds.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        return req
    }
}
