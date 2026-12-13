import Foundation
import Testing
@testable import Monolith

@Suite("AI4 F-14 Body Comp Smoothing & Scan Anchors")
struct BodyCompSmoothingTests {
    @Test func photoEstimateCapsAtPlusMinusOnePointFiveAndUses14DayWindow() {
        let now = Date(timeIntervalSince1970: 1_765_600_000)
        let recentScan = BodyCompSmoothing.Reading(
            recordedAt: now.addingTimeInterval(-5 * 86_400),
            rawBfPct: 18.0,
            smoothedBfPct: 18.0,
            confidence: 0.98,
            isScanAnchor: true,
            modality: "inbody"
        )
        let staleReading = BodyCompSmoothing.Reading(
            recordedAt: now.addingTimeInterval(-30 * 86_400),
            rawBfPct: 26.0,
            smoothedBfPct: 26.0,
            confidence: 0.7,
            isScanAnchor: false,
            modality: "photo"
        )

        let res = BodyCompSmoothing.smooth(
            rawBfPct: 24.0,
            baselineBfPct: 18.0,
            history: [recentScan, staleReading],
            now: now,
            isScanAnchor: false
        )
        #expect(res.clampedToCap == true)
        #expect(res.cappedBfPct == 19.5)
        // Weighted average: (19.5 * 1 + 18.0 * 2) / 3 = 18.5
        #expect(res.smoothedBfPct == 18.5)
    }

    @Test func scanAnchorIsNeverCapped() {
        let res = BodyCompSmoothing.smooth(
            rawBfPct: 14.2,
            baselineBfPct: 18.0,
            history: [],
            isScanAnchor: true
        )
        #expect(res.clampedToCap == false)
        #expect(res.smoothedBfPct == 14.2)
    }

    @Test func bodyCompStoreRoundTripsScanAnchors() {
        let suite = UserDefaults(suiteName: "monolith.test.ai4.\(UUID().uuidString)")!
        let store = BodyCompStore(defaults: suite)
        let reading = BodyCompSmoothing.Reading(
            recordedAt: Date(timeIntervalSince1970: 1_765_600_000),
            rawBfPct: 16.8,
            smoothedBfPct: 16.8,
            confidence: 0.96,
            isScanAnchor: true,
            modality: "inbody",
            weightKg: 82.4,
            skeletalMuscleMassKg: 39.2
        )
        store.append(reading)
        let loaded = store.loadAll()
        #expect(loaded.count == 1)
        #expect(loaded[0].modality == "inbody")
        #expect(loaded[0].skeletalMuscleMassKg == 39.2)
    }

    @Test func aiBodyCompClientRequiresSignedInTokenAndAttachesBearerHeader() async {
        let client = AiBodyCompClient(tokenProvider: { nil })
        do {
            _ = try await client.extractScan(.init(signedImageUrl: "https://example.com/scan.jpg", modality: "inbody"))
            Issue.record("Expected AiAuthError.signedOut when signed out")
        } catch let error as AiAuthError {
            #expect(error == .signedOut)
            #expect(error.localizedDescription == "Sign in to use AI features")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        let req = try? AiAuthToken.authorizedRequest(
            url: URL(string: "https://example.com/v1/ai/bodycomp")!,
            tokenProvider: { "test-jwt-token" }
        )
        #expect(req?.value(forHTTPHeaderField: "Authorization") == "Bearer test-jwt-token")
    }
}
