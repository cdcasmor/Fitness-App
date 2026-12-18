import XCTest
@testable import Monolith

/// Mirrors test-fixtures/nsod/readiness.v1.json (D-35); expected values are the owner's, never edit.
final class ReadinessTests: XCTestCase {
    private typealias Z = [Readiness.Signal: Double]

    func testMatrixRows() {
        let rows: [(String, Z, Double, Int?, Bool, Bool)] = [
            ("R01", [.hrv: 0, .rhr: 0, .sleep: 0, .rpe: 0, .load: 0], 0, 75, false, false),
            ("R02", [.hrv: 1.4, .rhr: 1, .sleep: 1.2, .rpe: 0.8, .load: 0.2], 1.08, 91, false, true),
            ("R03", [.hrv: -2, .rhr: -1.5, .sleep: -1.5, .rpe: -1, .load: -0.5], -1.5, 53, true, false),
            ("R04", [.hrv: -1.8, .rhr: -1.4, .sleep: -1.6, .rpe: -1, .load: -1], -1.49, 53, false, false),
            ("R07", [.hrv: -1.6, .sleep: -1.4], -1.52, 52, true, false),
            ("R11", [.hrv: -3, .rhr: -3, .sleep: -3, .rpe: -3, .load: -3], -3, 30, true, false),
            ("R12", [.hrv: 0, .rhr: 0, .sleep: 0, .rpe: 0, .load: 0.5], 0.05, 76, false, false),
            ("R14", [.hrv: 2, .rhr: 1.5, .sleep: 1.5, .rpe: -0.8, .load: 0], 1.18, 93, false, false),
        ]
        for (id, z, rf, score, deload, surplus) in rows {
            let r = Readiness.composite(z, readinessDays: 60)
            XCTAssertEqual(r.rfZ, rf, accuracy: 0.0001, id)
            XCTAssertEqual(r.score, score, id)
            XCTAssertEqual(r.deload, deload, id)
            XCTAssertEqual(r.surplus, surplus, id)
        }
    }

    func testNotReadyStates() {
        XCTAssertEqual(Readiness.composite([:], rpeDays: 4).state, .calibrating)
        XCTAssertEqual(Readiness.composite([:], healthDenied: true, rpeDays: 3).state, .unavailable)
        XCTAssertEqual(Readiness.composite([.rhr: -2, .load: -2]).state, .calibrating)
        XCTAssertNil(Readiness.composite([.rpe: -1], rpeDays: 14).score)
    }

    func testZeroVarianceAndStaleness() {
        let mean = Readiness.SignalInput(today: 50, baseline: Array(repeating: 50, count: 28))
        let r = Readiness.compute([.hrv: .init(today: 50, baseline: Array(repeating: 60, count: 28)),
                                   .rhr: mean, .sleep: mean, .rpe: mean, .load: mean], readinessDays: 60)
        XCTAssertEqual(r.z[.hrv], -2)
        XCTAssertEqual(r.score, 65)
        let stale = Readiness.SignalInput(today: 10, ageHours: 40, baseline: Array(repeating: 60, count: 28))
        XCTAssertNil(Readiness.compute([.hrv: stale, .sleep: stale]).z[.hrv])
    }

    func testDownOnlyLockAndBands() {
        let peak: Z = [.hrv: 1.4, .rhr: 1, .sleep: 1.2, .rpe: 0.8, .load: 0.2]
        XCTAssertFalse(Readiness.composite(peak, readinessDays: 29).surplus)
        XCTAssertTrue(Readiness.composite(peak, readinessDays: 30).surplus)
        XCTAssertEqual([90, 89, 64, 63, 54, 53].map { Readiness.band(forScore: $0) }, [.peak, .ready, .ready, .moderate, .moderate, .recover])
    }
}
