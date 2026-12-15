import XCTest
@testable import Monolith

/// Mirrors packages/nsod/test/readiness.test.ts "NSOD v2 readiness effect".
final class ReadinessAdjustTests: XCTestCase {
    private let t = ReadinessAdjust.Target(sets: 3, repsTarget: 8, loadKg: 100, incrementKg: 2.5)

    func testDeloadCutsLoadOnly() {
        let r = ReadinessAdjust.apply(t, deload: true, surplus: false, deloadWeek: false)
        XCTAssertEqual(r.rule, .deload)
        XCTAssertEqual(r.target, .init(sets: 3, repsTarget: 8, loadKg: 85, incrementKg: 2.5))
        var odd = t; odd.loadKg = 62.5
        XCTAssertEqual(ReadinessAdjust.apply(odd, deload: true, surplus: false, deloadWeek: false).target.loadKg, 52.5)
    }

    func testSurplusAddsOneSetWithinCap() {
        XCTAssertEqual(ReadinessAdjust.apply(t, deload: false, surplus: true, deloadWeek: false).target.sets, 4)
        var five = t; five.sets = 5
        XCTAssertEqual(ReadinessAdjust.apply(five, deload: false, surplus: true, deloadWeek: false).rule, .none)
    }

    func testDeloadWeekWinsAndBodyweightUnchanged() {
        XCTAssertEqual(ReadinessAdjust.apply(t, deload: true, surplus: false, deloadWeek: true).rule, .none)
        let bw = ReadinessAdjust.Target(sets: 3, repsTarget: 12, loadKg: 0, incrementKg: 0)
        XCTAssertEqual(ReadinessAdjust.apply(bw, deload: true, surplus: false, deloadWeek: false).target.loadKg, 0)
    }

    func testRuleFromResult() {
        let low = Readiness.composite([.hrv: -3, .rhr: -3, .sleep: -3, .rpe: -3, .load: -3])
        XCTAssertEqual(ReadinessAdjust.rule(for: low, deloadWeek: false), .deload)
        XCTAssertEqual(ReadinessAdjust.rule(for: low, deloadWeek: true), .none)
        XCTAssertEqual(ReadinessAdjust.rule(for: nil, deloadWeek: false), .none)
        XCTAssertEqual(ReadinessAdjust.rule(for: Readiness.composite([:]), deloadWeek: false), .none)
    }

    func testSessionModelStartsWithLighterLoads() {
        let p = PlannedExercise(sessionIndex: 0, order: 0, block: 1,
                                exerciseId: ExerciseCatalog.all.first { $0.equipment == .barbell }!.id,
                                sets: 3, repMin: 6, repMax: 10, rpeTarget: 8)
        p.loadKg = 100
        let m = ActiveSessionModel(label: "Test", planned: [p], soreness: .none, mobility: false, readiness: .deload)
        XCTAssertEqual(m.exercises[0].sets.count, 3)
        XCTAssertEqual(m.exercises[0].sets[0].load, Format.kg(85))
    }
}
