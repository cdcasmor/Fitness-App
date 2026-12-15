import XCTest
@testable import Monolith

final class PlateCalculatorTests: XCTestCase {
    func testHundredKg() { XCTAssertEqual(PlateCalculator.perSide(totalKg: 100), [25, 15]) }
    func testOddLoad() { XCTAssertEqual(PlateCalculator.perSide(totalKg: 62.5), [20, 1.25]) }
    func testEmptyBar() { XCTAssertEqual(PlateCalculator.describe(totalKg: 20), "Empty bar (20 kg)") }
    func testBelowBarIsNil() { XCTAssertNil(PlateCalculator.perSide(totalKg: 15)) }
    func testUnreachableIsNil() { XCTAssertNil(PlateCalculator.perSide(totalKg: 21)) }
    func testDescribe() { XCTAssertEqual(PlateCalculator.describe(totalKg: 142.5), "Per side: 25 + 25 + 10 + 1.25 · bar 20 kg") }
}
