import Foundation

extension PrivateMediaClient {
    /// Removes a private photo and its `media` row (audit 18 Dec: meal photos are deleted once the AI
    /// estimate is back; only the itemised breakdown is kept). Own-folder RLS allows the delete.
    func deletePrivatePhoto(at storagePath: String) async throws {
        guard let creds = credentialsProvider() else { throw AiAuthError.signedOut }
        var req = URLRequest(url: creds.supabaseURL.appendingPathComponent("storage/v1/object/user_media/\(storagePath)"))
        req.httpMethod = "DELETE"
        req.setValue(creds.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(creds.accessToken)", forHTTPHeaderField: "Authorization")
        let (_, resp) = try await transport(req)
        guard (200..<300).contains(resp.statusCode) || resp.statusCode == 404 else { throw URLError(.cannotRemoveFile) }
        let encoded = storagePath.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? storagePath
        let rowReq = restRequest(creds: creds, path: "rest/v1/media", query: "storage_path=eq.\(encoded)", method: "DELETE")
        _ = try await transport(rowReq)
    }
}
