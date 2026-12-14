import Foundation
import Testing
@testable import Monolith

@Suite("N2 Private user_media Uploads, Body-Comp & Signed URLs")
struct PrivateMediaClientTests {
    private actor RequestRecorder {
        var requests: [URLRequest] = []
        func append(_ req: URLRequest) { requests.append(req) }
    }

    @Test func uploadsUnderUserIdPrefixWritesMediaRowAndReturnsSignedUrlNeverPublic() async throws {
        let recorder = RequestRecorder()
        let creds = PrivateMediaClient.Credentials(
            supabaseURL: URL(string: "https://staging.supabase.co")!,
            anonKey: "anon-test-key",
            accessToken: "jwt-test-token",
            userId: "test-user-1"
        )
        let client = PrivateMediaClient(
            credentialsProvider: { creds },
            transport: { req in
                await recorder.append(req)
                let path = req.url?.path ?? ""
                if path.contains("/storage/v1/object/sign/user_media/") {
                    let data = Data("{\"signedURL\":\"/object/sign/user_media/test-user-1/scans/demo.jpg?token=sig123\"}".utf8)
                    return (data, HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
                }
                return (Data("[]".utf8), HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!)
            }
        )

        let receipt = try await client.uploadPrivatePhoto(
            jpegData: Data([0xFF, 0xD8, 0xFF]),
            kind: .scan,
            bodyCompId: "bc-1"
        )

        #expect(receipt.storagePath.hasPrefix("test-user-1/scans/"))
        #expect(receipt.storagePath.hasSuffix(".jpg"))
        #expect(receipt.signedURL.absoluteString.contains("/storage/v1/object/sign/user_media/"))
        #expect(!receipt.signedURL.absoluteString.contains("/object/public/"))

        let reqs = await recorder.requests
        #expect(reqs.count == 3)
        #expect(reqs[0].url?.path.contains("/storage/v1/object/user_media/test-user-1/scans/") == true)
        #expect(reqs[0].value(forHTTPHeaderField: "Authorization") == "Bearer jwt-test-token")
        #expect(reqs[1].url?.path.hasSuffix("/rest/v1/media") == true)
        let mediaBody = String(data: reqs[1].httpBody ?? Data(), encoding: .utf8) ?? ""
        #expect(mediaBody.contains("\"kind\":\"scan\""))
        #expect(mediaBody.contains("\"body_comp_id\":\"bc-1\""))
        #expect(reqs[2].url?.path.contains("/storage/v1/object/sign/user_media/") == true)
    }

    @Test func insertsBodyCompRowAndFetchesHistory() async throws {
        let creds = PrivateMediaClient.Credentials(
            supabaseURL: URL(string: "https://staging.supabase.co")!,
            anonKey: "anon-test-key",
            accessToken: "jwt-test-token",
            userId: "test-user-1"
        )
        let sampleBC = """
        [{"id":"bc-9","measured_at":"2026-12-13T18:00:00Z","modality":"scan","bf_pct_raw":16.8,"bf_pct_smoothed":16.8,"weight_kg":82.4,"lean_mass_kg":68.6,"confidence":0.95,"notes":"InBody 570"}]
        """
        let sampleMedia = """
        [{"id":"m-1","kind":"scan","storage_path":"test-user-1/scans/a.jpg","body_comp_id":"bc-9","created_at":"2026-12-13T18:00:00Z"}]
        """
        let client = PrivateMediaClient(
            credentialsProvider: { creds },
            transport: { req in
                let path = req.url?.path ?? ""
                let body = path.hasSuffix("/rest/v1/media") ? sampleMedia : sampleBC
                return (Data(body.utf8), HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
            }
        )

        let inserted = try await client.insertBodyComp(
            modality: "scan", bfRaw: 16.8, bfSmoothed: 16.8, weightKg: 82.4,
            leanMassKg: 68.6, confidence: 0.95, notes: "InBody 570"
        )
        #expect(inserted.id == "bc-9")
        #expect(inserted.modality == "scan")

        let history = try await client.fetchHistory()
        #expect(history.entries.count == 1)
        #expect(history.media.count == 1)
        #expect(history.media[0].body_comp_id == "bc-9")
    }

    @Test func throwsSignedOutWhenCredentialsMissing() async {
        let client = PrivateMediaClient(credentialsProvider: { nil })
        do {
            _ = try await client.uploadPrivatePhoto(jpegData: Data([1, 2]), kind: .food)
            Issue.record("Expected AiAuthError.signedOut")
        } catch let err as AiAuthError {
            #expect(err == .signedOut)
            #expect(err.localizedDescription == "Sign in to use AI features")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
