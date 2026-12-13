import Foundation
import Testing
@testable import Monolith

struct BodyCompUITests {
    @Test func deferralStateCapsAtTwoDeferrals() {
        var state = BodyCompModels.DeferralState()
        #expect(state.canDefer)
        #expect(state.label == "Deferred 0 of 2 times")
        let first = state.deferOnce()
        let second = state.deferOnce()
        #expect(first)
        #expect(second)
        #expect(!state.canDefer)
        let third = state.deferOnce()
        #expect(!third)
        #expect(state.label == "Deferred 2 of 2 times")
    }

    @Test func captureAnglesProgressFrontSideBack() {
        #expect(BodyCompModels.CaptureAngle.front.next == .side)
        #expect(BodyCompModels.CaptureAngle.side.next == .back)
        #expect(BodyCompModels.CaptureAngle.back.next == nil)
        #expect(BodyCompModels.CaptureAngle.side.cameraTag == "CAM_02 // LATERAL_AXIS")
    }

    @Test func placeholderResultComputesLeanMassAndTwelveWeekTrend() {
        let result = BodyCompModels.ResultPreview.placeholder(weightKg: 100)
        #expect(result.trend.count == 12)
        #expect(result.trend.filter(\.isScanAnchor).count == 3)
        #expect(abs(result.leanMassKg - 80.2) < 0.01)

        let fallback = BodyCompModels.ResultPreview.placeholder(weightKg: 0)
        #expect(fallback.weightKg == 84.0)
    }
}
