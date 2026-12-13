import Foundation
import Testing
@testable import Monolith

struct ProfileSettingsTests {
    @Test func experienceShortLabelsMatchSettingsScreen() {
        #expect(ProfileFormatting.experienceShort(.beginner) == "BEGINNER")
        #expect(ProfileFormatting.experienceShort(.intermediate) == "INTERMEDIATE")
        #expect(ProfileFormatting.experienceShort(.advanced) == "ADVANCED")
    }

    @Test func equipmentSummaryHandlesSingularAndPlural() {
        #expect(ProfileFormatting.equipmentSummary(1) == "1 ITEM")
        #expect(ProfileFormatting.equipmentSummary(5) == "5 ITEMS")
        #expect(ProfileFormatting.equipmentSummary(0) == "0 ITEMS")
    }

    @Test func dobFieldLabelFormatsUppercaseDate() {
        var comps = DateComponents(year: 1995, month: 7, day: 4, hour: 12)
        comps.timeZone = TimeZone(identifier: "UTC")
        let date = Calendar(identifier: .gregorian).date(from: comps)!
        #expect(ProfileFormatting.dobFieldLabel(date) == "04 JUL 1995")
    }
}
