import Foundation
import Testing
@testable import Monolith

struct WorkoutEstimatesTests {
    @Test func blockDurationReflectsSetsAndBlockRestTimes() {
        let compound = [
            WorkoutEstimates.SlotSpec(block: 1, sets: 3, rpeTarget: 8.5, equipment: .barbell),
            WorkoutEstimates.SlotSpec(block: 1, sets: 3, rpeTarget: 8.5, equipment: .barbell),
        ]
        // 6 sets * 210s = 1260s = 21 min
        #expect(WorkoutEstimates.blockDurationMinutes(for: compound) == 21)

        let finisher = [
            WorkoutEstimates.SlotSpec(block: 3, sets: 2, rpeTarget: 8.5, equipment: .cable),
        ]
        // 2 sets * 90s = 180s = 3 min
        #expect(WorkoutEstimates.blockDurationMinutes(for: finisher) == 3)
        #expect(WorkoutEstimates.blockDurationMinutes(for: []) == 0)
    }

    @Test func summaryEstimatesDurationKcalEquipmentAndObjectives() {
        let slots: [WorkoutEstimates.SlotSpec] = [
            .init(block: 1, sets: 3, rpeTarget: 8.5, equipment: .barbell),
            .init(block: 2, sets: 3, rpeTarget: 8.5, equipment: .dumbbell),
            .init(block: 2, sets: 3, rpeTarget: 8.5, equipment: .cable),
            .init(block: 3, sets: 2, rpeTarget: 8.5, equipment: .dumbbell),
        ]
        let summary = WorkoutEstimates.summary(sessionLabel: "UPPER A", goal: .hypertrophy, week: 2, slots: slots)
        // Work: 3*210 + 6*135 + 2*90 = 630 + 810 + 180 = 1620s + 360s warmup = 1980s = 33 min
        #expect(summary.durationMinutes == 33)
        #expect(summary.difficultyLabel == "RPE 8.5")
        #expect(summary.estKcal > 150)
        #expect(summary.estKcal % 5 == 0)
        #expect(summary.equipment == [.barbell, .cable, .dumbbell])
        #expect(summary.objectives.count == 3)
        #expect(summary.overview.lowercased().contains("upper-body"))
    }

    @Test func deloadWeekChangesDifficultyAndLowerBodyCopy() {
        let slots: [WorkoutEstimates.SlotSpec] = [
            .init(block: 1, sets: 3, rpeTarget: 7.0, equipment: .barbell),
        ]
        let summary = WorkoutEstimates.summary(sessionLabel: "LOWER A", goal: .strength, week: 6, slots: slots)
        #expect(summary.difficultyLabel == "DELOAD")
        #expect(summary.overview.lowercased().contains("deload"))
        #expect(summary.overview.lowercased().contains("lower-body"))
    }

    @Test func equipmentBadgeCoversEveryCaseAndNil() {
        for eq in Equipment.allCases {
            #expect(WorkoutEstimates.equipmentBadge(for: eq).count == 2)
        }
        #expect(WorkoutEstimates.equipmentBadge(for: nil) == "EX")
    }
}
