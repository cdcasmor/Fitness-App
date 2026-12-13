import Foundation
import Testing
@testable import Monolith

@Suite("E1 Email 6-Digit OTP Flow & Resend Cooldown")
struct EmailOtpTests {
    private actor StubTransport: HTTPTransport {
        var requests: [URLRequest] = []
        let handler: @Sendable (URLRequest) -> (Data, HTTPURLResponse)

        init(handler: @escaping @Sendable (URLRequest) -> (Data, HTTPURLResponse)) {
            self.handler = handler
        }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            requests.append(request)
            return handler(request)
        }
    }

    @Test func resendCooldownCountsDownAndAllowsResendAtZero() {
        let start = Date(timeIntervalSince1970: 1_765_600_000)
        let cooldown = OtpResendCooldown(cooldownSeconds: 60, sentAt: start)

        #expect(cooldown.remainingSeconds(at: start) == 60)
        #expect(!cooldown.canResend(at: start.addingTimeInterval(30)))
        #expect(cooldown.remainingSeconds(at: start.addingTimeInterval(45)) == 15)
        #expect(cooldown.remainingSeconds(at: start.addingTimeInterval(60)) == 0)
        #expect(cooldown.canResend(at: start.addingTimeInterval(60)))
    }

    @Test func signInWithOtpAndVerifyOtpSendEmailTypeAndMapErrorsClearly() async throws {
        let config = SupabaseConfig(
            url: URL(string: "https://staging.supabase.co"),
            anonKey: "anon-test-key",
            appleSignInEnabled: false
        )
        let transport = StubTransport { req in
            let path = req.url?.path ?? ""
            if path.hasSuffix("/auth/v1/otp") {
                return (Data("{}".utf8), HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
            }
            let body = String(data: req.httpBody ?? Data(), encoding: .utf8) ?? ""
            if body.contains("\"token\":\"123456\"") {
                let ok = """
                {"access_token":"jwt-otp","refresh_token":"ref-otp","expires_in":3600,"user":{"id":"test-user-1","email":"athlete@example.com"}}
                """
                return (Data(ok.utf8), HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
            }
            return (Data("{}".utf8), HTTPURLResponse(url: req.url!, statusCode: 403, httpVersion: nil, headerFields: nil)!)
        }

        let client = AuthClient(config: config, transport: transport)
        try await client.signInWithOtp(email: "  Athlete@Example.com ")

        let session = try await client.verifyOtp(email: "athlete@example.com", code: "123 456")
        #expect(session.accessToken == "jwt-otp")
        #expect(session.userId == "test-user-1")

        let reqs = await transport.requests
        let otpBody = String(data: reqs[0].httpBody ?? Data(), encoding: .utf8) ?? ""
        #expect(otpBody.contains("\"email\":\"athlete@example.com\""))
        #expect(!otpBody.contains("redirect"))

        let verifyBody = String(data: reqs[1].httpBody ?? Data(), encoding: .utf8) ?? ""
        #expect(verifyBody.contains("\"type\":\"email\""))
        #expect(verifyBody.contains("\"token\":\"123456\""))

        do {
            _ = try await client.verifyOtp(email: "athlete@example.com", code: "999999")
            Issue.record("Expected invalidOrExpiredCode")
        } catch let err as AuthError {
            #expect(err == .invalidOrExpiredCode)
            #expect(err.userMessage.contains("6-digit"))
        }
    }
}
