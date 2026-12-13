import Foundation
import Testing
@testable import Monolith

struct OnboardingFlowTests {
    @Test func dobFormatsUppercaseDayMonthYear() {
        var comps = DateComponents(year: 1998, month: 3, day: 28, hour: 12)
        comps.timeZone = TimeZone(identifier: "UTC")
        let date = Calendar(identifier: .gregorian).date(from: comps)!
        #expect(OnboardingFormatting.dobDisplay(date) == "28 MAR 1998")
    }

    @Test func utcOffsetFormatsPositiveNegativeAndZero() {
        let date = Date(timeIntervalSince1970: 1_765_600_000) // Dec 2025 (standard time)
        #expect(OnboardingFormatting.utcOffsetLabel(for: "UTC", at: date) == "UTC+00:00")
        #expect(OnboardingFormatting.utcOffsetLabel(for: "America/Chicago", at: date) == "UTC-06:00")
        #expect(OnboardingFormatting.utcOffsetLabel(for: "Asia/Tokyo", at: date) == "UTC+09:00")
        #expect(OnboardingFormatting.utcOffsetLabel(for: "Invalid/Zone", at: date) == "UTC+00:00")
    }

    @Test func makeProfileCopiesDraftAndRespectsAdultGate() {
        let draft = OnboardingDraft()
        draft.displayName = "  test-user-1  "
        draft.goal = .strength
        draft.experience = .advanced
        draft.days = 5
        draft.units = .imperial
        draft.heightCm = "185"
        draft.weightKg = "95"
        draft.timezoneId = "America/Chicago"
        draft.dob = Calendar.current.date(byAdding: .year, value: -18, to: .now)!
        #expect(draft.isAdult)

        let profile = draft.makeProfile()
        #expect(profile.displayName == "test-user-1")
        #expect(profile.goal == .strength)
        #expect(profile.experience == .advanced)
        #expect(profile.daysPerWeek == 5)
        #expect(profile.units == .imperial)
        #expect(profile.heightCm == 185)
        #expect(profile.weightKg == 95)
        #expect(profile.timezoneId == "America/Chicago")
    }
}
