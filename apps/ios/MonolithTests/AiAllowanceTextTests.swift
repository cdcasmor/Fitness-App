import Foundation
import Testing
@testable import Monolith

@Suite("D-58 AI allowance messages")
struct AiAllowanceTextTests {
    @Test func readsTheServerCodeAndScope() {
        let body = Data(#"{"error":"ai_budget","scope":"month","resetsAt":"2027-02-01T00:00:00.000Z","tier":"premium"}"#.utf8)
        let e = AiHTTPError(status: 429, body: body)
        #expect(e.code == "ai_budget" && e.scope == "month" && e.resetsAt != nil)
        #expect(AiErrorText.message(for: e).hasPrefix("You've used this month's AI allowance."))
    }

    @Test func eachLimitHasItsOwnWords() {
        func text(_ code: String, _ scope: String? = nil) -> String {
            AiErrorText.message(for: AiHTTPError(status: 402, code: code, scope: scope))
        }
        #expect(text("premium_required") == "This is a Premium feature.")
        #expect(text("ai_allowance", "week").contains("3 free AI food logs"))
        #expect(text("ai_budget", "day").contains("today"))
        #expect(text("ai_paused").contains("paused"))
        // Old servers send no code: the status message still applies.
        #expect(AiErrorText.message(for: AiHTTPError(status: 502, body: nil)).contains("temporary hiccup"))
    }
}
