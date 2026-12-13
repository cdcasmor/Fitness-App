import Foundation

/// UI-only models and labelled M6 placeholders for Check-In Due Lock and Body Composition
/// (`check_in_due_lock`, `body_composition_capture_1/2`, `body_composition_result`).
enum BodyCompModels {
    enum CaptureAngle: Int, CaseIterable, Identifiable, Sendable {
        case front = 0
        case side = 1
        case back = 2

        var id: Int { rawValue }

        var title: String {
            switch self {
            case .front: "FRONT"
            case .side: "SIDE"
            case .back: "BACK"
            }
        }

        var cameraTag: String {
            switch self {
            case .front: "CAM_01 // ANTERIOR_AXIS"
            case .side: "CAM_02 // LATERAL_AXIS"
            case .back: "CAM_03 // POSTERIOR_AXIS"
            }
        }

        var stepNumber: String { String(format: "%02d", rawValue + 1) }

        var next: CaptureAngle? {
            CaptureAngle(rawValue: rawValue + 1)
        }
    }

    struct DeferralState: Equatable, Sendable {
        var count: Int = 0
        let maxDeferrals: Int = 2

        var canDefer: Bool { count < maxDeferrals }

        var label: String { "Deferred \(count) of \(maxDeferrals) times" }

        mutating func deferOnce() -> Bool {
            guard canDefer else { return false }
            count += 1
            return true
        }
    }

    struct TrendPoint: Identifiable, Equatable, Sendable {
        let id: Int
        let weekLabel: String
        let rawPct: Double
        let smoothedPct: Double
        let isScanAnchor: Bool
    }

    struct ResultPreview: Equatable, Sendable {
        let smoothedBodyFatPct: Double
        let rawBodyFatPct: Double
        let confidence: Double
        let fourWeekDeltaPct: Double
        let weightKg: Double
        let trend: [TrendPoint]

        var leanMassKg: Double {
            guard weightKg > 0 else { return 0 }
            return weightKg * (1.0 - smoothedBodyFatPct / 100.0)
        }

        /// Labelled M6 AI preview sample used until the M6 body-composition model ships.
        static func placeholder(weightKg: Double) -> ResultPreview {
            let safeWeight = weightKg > 0 ? weightKg : 84.0
            let points: [TrendPoint] = [
                .init(id: 1, weekLabel: "W01", rawPct: 21.5, smoothedPct: 21.5, isScanAnchor: true),
                .init(id: 2, weekLabel: "W02", rawPct: 21.2, smoothedPct: 21.3, isScanAnchor: false),
                .init(id: 3, weekLabel: "W03", rawPct: 21.6, smoothedPct: 21.2, isScanAnchor: false),
                .init(id: 4, weekLabel: "W04", rawPct: 21.0, smoothedPct: 21.0, isScanAnchor: false),
                .init(id: 5, weekLabel: "W05", rawPct: 21.3, smoothedPct: 20.8, isScanAnchor: true),
                .init(id: 6, weekLabel: "W06", rawPct: 20.7, smoothedPct: 20.7, isScanAnchor: false),
                .init(id: 7, weekLabel: "W07", rawPct: 20.9, smoothedPct: 20.5, isScanAnchor: false),
                .init(id: 8, weekLabel: "W08", rawPct: 20.4, smoothedPct: 20.4, isScanAnchor: false),
                .init(id: 9, weekLabel: "W09", rawPct: 20.6, smoothedPct: 20.3, isScanAnchor: false),
                .init(id: 10, weekLabel: "W10", rawPct: 20.1, smoothedPct: 20.1, isScanAnchor: false),
                .init(id: 11, weekLabel: "W11", rawPct: 20.2, smoothedPct: 20.0, isScanAnchor: false),
                .init(id: 12, weekLabel: "W12", rawPct: 19.2, smoothedPct: 19.8, isScanAnchor: true),
            ]
            return ResultPreview(
                smoothedBodyFatPct: 19.8,
                rawBodyFatPct: 19.2,
                confidence: 0.71,
                fourWeekDeltaPct: -0.6,
                weightKg: safeWeight,
                trend: points
            )
        }
    }
}
