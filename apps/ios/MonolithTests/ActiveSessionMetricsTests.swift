import Foundation
import Testing
@testable import Monolith

struct ActiveSessionMetricsTests {
    @Test func clockFormatsMinutesSecondsAndHours() {
        #expect(ActiveSessionMetrics.formatClock(0) == "00:00")
        #expect(ActiveSessionMetrics.formatClock(1421) == "23:41")
        #expect(ActiveSessionMetrics.formatClock(3665) == "1:01:05")
        #expect(ActiveSessionMetrics.formatClock(-5) == "00:00")
    }

    @Test func restFormattingAndBlockDurationsMatchSpec() {
        #expect(ActiveSessionMetrics.formatRest(132) == "02:12")
        #expect(ActiveSessionMetrics.formatRest(0) == "00:00")
        #expect(ActiveSessionMetrics.restSeconds(forBlock: 1) == 180)
        #expect(ActiveSessionMetrics.restSeconds(forBlock: 2) == 75)
        #expect(ActiveSessionMetrics.restSeconds(forBlock: 3) == 30)
    }

    @Test func dayNumberWrapsWithinDaysPerWeek() {
        #expect(ActiveSessionMetrics.dayNumber(completedSessions: 0, daysPerWeek: 4) == 1)
        #expect(ActiveSessionMetrics.dayNumber(completedSessions: 3, daysPerWeek: 4) == 4)
        #expect(ActiveSessionMetrics.dayNumber(completedSessions: 4, daysPerWeek: 4) == 1)
    }

    @Test func activeSecondsNeverDropsBelowZero() {
        #expect(ActiveSessionMetrics.activeSeconds(elapsed: 1200, accumulatedRest: 300) == 900)
        #expect(ActiveSessionMetrics.activeSeconds(elapsed: 100, accumulatedRest: 250) == 0)
    }

    @Test func setNumbersAndBlockTitlesFormatInStitchStyle() {
        #expect(ActiveSessionMetrics.setNumber(0) == "01")
        #expect(ActiveSessionMetrics.setNumber(9) == "10")
        #expect(ActiveSessionMetrics.blockTitle(for: 1) == "BLOCK 01 // HEAVY COMPOUND")
        #expect(ActiveSessionMetrics.blockTitle(for: 2) == "BLOCK 02 // ACCESSORY")
        #expect(ActiveSessionMetrics.blockTitle(for: 3) == "BLOCK 03 // FINISHER")
    }
}
