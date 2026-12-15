import XCTest
@testable import Monolith

final class ChangeProgramTests: XCTestCase {
    func testDraftPrefillsFromProfile() {
        let p = Profile(experience: .advanced, daysPerWeek: 5, timezoneId: "UTC", units: .metric, equipment: [.barbell, .dumbbell])
        p.goal = .strength
        p.bodyGoal = .leanBulk
        p.sessionLengthMin = 75
        p.weightKg = 82
        let d = OnboardingDraft.from(profile: p)
        XCTAssertEqual(d.goal, .strength)
        XCTAssertEqual(d.bodyGoal, .leanBulk)
        XCTAssertEqual(d.days, 5)
        XCTAssertEqual(d.sessionLengthMin, 75)
        XCTAssertEqual(d.experience, .advanced)
        XCTAssertEqual(d.equipment, [.barbell, .dumbbell])
        XCTAssertEqual(d.weightKg, "82.0")
    }
}
