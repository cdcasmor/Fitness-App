import Foundation
import Testing
@testable import Monolith

struct CommandCenterTests {
    @Test func disconnectedReadinessShowsConnectHealthAndZeroDial() {
        let state = CommandCenterMetrics.ReadinessState.disconnected
        #expect(!state.isConnected)
        #expect(state.dialFraction == 0)
        #expect(state.dialLabel == "--%")
        #expect(state.statusBadge == "Connect Apple Health")
        #expect(state.strain == "--")
        #expect(state.sleepArc == "--")
        #expect(state.hrv == "--")
    }

    @Test func connectedReadinessClampsPercentAndFormatsLabel() {
        let state = CommandCenterMetrics.ReadinessState(
            isConnected: true,
            scorePercent: 86,
            strain: "14.2",
            sleepArc: "7H 42M",
            hrv: "68 MS"
        )
        #expect(state.dialFraction == 0.86)
        #expect(state.dialLabel == "86%")
        #expect(state.statusBadge == "Health connected")

        let over = CommandCenterMetrics.ReadinessState(
            isConnected: true, scorePercent: 140, strain: "18", sleepArc: "8H", hrv: "80"
        )
        #expect(over.dialFraction == 1.0)
        #expect(over.dialLabel == "100%")
    }

    @Test func weekSegmentsMapMondayFirstAndMarkToday() {
        // Sunday = weekday 1 in Gregorian Calendar -> index 6 ("S")
        let sunSegments = CommandCenterMetrics.weekSegments(trainedDays: [1, 3], daysPerWeek: 4, todayWeekday: 1)
        #expect(sunSegments.count == 7)
        #expect(sunSegments.map(\.letter) == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(sunSegments.filter(\.isCompleted).map(\.id) == [1, 3])
        #expect(sunSegments[6].isToday)
        #expect(sunSegments.filter(\.isTargetSlot).count == 4)

        // Monday = weekday 2 -> index 0 ("M")
        let monSegments = CommandCenterMetrics.weekSegments(trainedDays: [], daysPerWeek: 3, todayWeekday: 2)
        #expect(monSegments[0].isToday)
        #expect(monSegments.filter(\.isCompleted).isEmpty)
    }

    @Test func metabolicSummaryComputesAdherenceAndBars() {
        let summary = CommandCenterMetrics.metabolicSummary(
            kcal: 2000,
            proteinG: 150,
            carbsG: 210,
            fatG: 65,
            kcalTarget: 2500,
            proteinTargetG: 150,
            carbsTargetG: 0,
            fatTargetG: 0
        )
        #expect(summary.hasTargets)
        #expect(summary.hasEntries)
        #expect(summary.bars.count == 4)
        // (2000/2500 = 0.8, 150/150 = 1.0) -> average 90%
        #expect(summary.adherencePercent == 90)
        #expect(summary.bars[0].readout == "2000 / 2500 KCAL")
        #expect(summary.bars[1].readout == "150 / 150 G")
    }

    @Test func metabolicSummaryHandlesMissingTargets() {
        let summary = CommandCenterMetrics.metabolicSummary(
            kcal: 0, proteinG: 0, carbsG: 0, fatG: 0, kcalTarget: 0, proteinTargetG: 0, carbsTargetG: 0, fatTargetG: 0
        )
        #expect(!summary.hasTargets)
        #expect(!summary.hasEntries)
        #expect(summary.adherencePercent == nil)
        #expect(summary.bars[0].readout == "0 / — KCAL")
    }

    /// Regression: the dashboard showed "63 / — G" for carbs while Nutrition showed "63 / 300 G".
    @Test func dashboardBarsMatchNutritionTab() {
        let summary = CommandCenterMetrics.metabolicSummary(
            kcal: 1200, proteinG: 90, carbsG: 63, fatG: 40,
            kcalTarget: 2600, proteinTargetG: 180, carbsTargetG: 300, fatTargetG: 80
        )
        let nutrition = NutritionDays.macroBars(
            kcal: 1200, proteinG: 90, carbsG: 63, fatG: 40,
            kcalTarget: 2600, proteinTargetG: 180, carbsTargetG: 300, fatTargetG: 80
        )
        #expect(summary.bars == nutrition)
        #expect(summary.bars[2].readout == "63 / 300 G")
        #expect(summary.bars[3].readout == "40 / 80 G")
    }

    @Test func macroStatusTrafficLight() {
        #expect(MacroStatus.of(id: "carbs", current: 63, target: 300) == .low)
        #expect(MacroStatus.of(id: "carbs", current: 280, target: 300) == .good)
        #expect(MacroStatus.of(id: "carbs", current: 330, target: 300) == .good)
        #expect(MacroStatus.of(id: "carbs", current: 331, target: 300) == .over)
        #expect(MacroStatus.of(id: "kcal", current: 3000, target: 2600) == .over)
        // Protein above target is fine for training: stays green.
        #expect(MacroStatus.of(id: "protein", current: 250, target: 180) == .good)
        #expect(MacroStatus.of(id: "protein", current: 120, target: 180) == .low)
        #expect(MacroStatus.of(id: "fat", current: 50, target: 0) == .none)
        #expect(MacroStatus.of(id: "fat", current: 0, target: 80) == .none)
    }

    @Test func goalAndPhaseTagsFormatCorrectly() {
        #expect(CommandCenterMetrics.shortGoalTag(for: .strength) == "STRENGTH")
        #expect(CommandCenterMetrics.shortGoalTag(for: .hypertrophy) == "HYPERTROPHY")
        #expect(CommandCenterMetrics.phaseTag(week: 1) == "PHASE 01")
        #expect(CommandCenterMetrics.phaseTag(week: 6) == "DELOAD")
    }
}
