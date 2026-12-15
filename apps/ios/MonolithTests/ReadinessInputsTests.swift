import HealthKit
import XCTest
@testable import Monolith

final class ReadinessInputsTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
    private func iv(_ a: Double, _ b: Double) -> DateInterval { DateInterval(start: t0.addingTimeInterval(a * 60), end: t0.addingTimeInterval(b * 60)) }

    /// R13: Watch + phone both log the same night; merged, not double-counted.
    func testOverlappingSleepMerges() {
        XCTAssertEqual(ReadinessInputs.mergedMinutes([iv(0, 420), iv(60, 480), iv(500, 530)]), 510)
        XCTAssertEqual(ReadinessInputs.mergedMinutes([]), 0)
    }

    /// R13: MONOLITH-authored or overlapping (±5 min) workouts are not external load.
    func testOwnAndOverlappingWorkoutsExcluded() {
        let workouts: [(interval: DateInterval, isOwn: Bool)] = [(iv(0, 60), false), (iv(100, 130), true), (iv(200, 230), false)]
        XCTAssertEqual(ReadinessInputs.externalMinutes(workouts, logged: [iv(232, 290)]), 60)
    }

    func testAcuteLoadAndRpeSignal() {
        XCTAssertEqual(ReadinessInputs.acuteLoad(externalMin: 30, stepsPrevDay: 10_000), 80)
        let rpe = ReadinessInputs.rpeSignal(sessionAverages: [7, 7, 8, 8, 9, 7])!
        XCTAssertEqual(rpe.today!, 8, accuracy: 0.001)
        XCTAssertEqual(rpe.baseline, [7, 7, 8])
        XCTAssertNil(ReadinessInputs.rpeSignal(sessionAverages: [8, 8])?.today)
    }

    func testOvernightDayKey() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Europe/London")!
        let evening = cal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 22))!
        let morning = cal.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 2))!
        XCTAssertEqual(ReadinessInputs.dayKey(evening, calendar: cal), ReadinessInputs.dayKey(morning, calendar: cal))
    }

    func testActivityTypes() {
        XCTAssertEqual(HealthService.activityType(forProtocolId: "alt_boxing"), .boxing)
        XCTAssertEqual(HealthService.activityType(forProtocolId: "alt_swim"), .swimming)
    }
}
