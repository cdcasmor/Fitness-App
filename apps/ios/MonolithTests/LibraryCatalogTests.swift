import Foundation
import Testing
@testable import Monolith

struct LibraryCatalogTests {
    @Test func allProtocolsIncludesProgramSessionsAndEndurance() {
        let items = LibraryCatalog.allProtocols(goal: .hypertrophy, daysPerWeek: 4)
        let programSessions = items.filter { $0.sessionIndex != nil }
        let endurance = items.filter { $0.category == .endurance }
        #expect(programSessions.count == ProgramTemplate.sessions.count)
        #expect(!endurance.isEmpty)
        #expect(items.allSatisfy { [.strength, .endurance, .quick].contains($0.category) })
    }

    @Test func categoryFilterSeparatesStrengthAndEndurance() {
        let items = LibraryCatalog.allProtocols(goal: .strength, daysPerWeek: 4)
        let strength = LibraryCatalog.filterProtocols(items, category: .strength, query: "")
        let endurance = LibraryCatalog.filterProtocols(items, category: .endurance, query: "")
        #expect(strength.allSatisfy { $0.category == .strength })
        #expect(endurance.allSatisfy { $0.category == .endurance })
        #expect(strength.count + endurance.count + items.filter { $0.category == .quick }.count == items.count)
        #expect(LibraryCatalog.filterProtocols(items, category: .quick, query: "").allSatisfy { $0.category == .quick || $0.durationMinutes <= 20 })
    }

    @Test func queryMatchesProtocolTitleAndMuscleKeywords() {
        let items = LibraryCatalog.allProtocols(goal: .hypertrophy, daysPerWeek: 4)
        let chestMatches = LibraryCatalog.filterProtocols(items, category: .all, query: "chest")
        #expect(chestMatches.contains { $0.title == "UPPER A" })
        #expect(chestMatches.contains { $0.title == "UPPER B" })
        #expect(!chestMatches.contains { $0.title == "LOWER A" })

        let vo2Matches = LibraryCatalog.filterProtocols(items, category: .all, query: "vo2")
        #expect(vo2Matches.count == 1)
        #expect(vo2Matches.first?.category == .endurance)
    }

    @Test func exerciseSearchMatchesNamePatternAndEquipment() {
        let benchMatches = LibraryCatalog.filterExercises(query: "bench")
        #expect(benchMatches.contains { $0.id == "bench_bb" })
        #expect(benchMatches.contains { $0.id == "bench_db" })

        let cableMatches = LibraryCatalog.filterExercises(query: "cable")
        #expect(!cableMatches.isEmpty)
        #expect(cableMatches.allSatisfy { $0.equipment == .cable || $0.name.lowercased().contains("cable") })

        #expect(LibraryCatalog.filterExercises(query: "   ").count == ExerciseCatalog.all.count)

        let strengthEx = LibraryCatalog.filterExercises(category: .strength, query: "")
        let enduranceEx = LibraryCatalog.filterExercises(category: .endurance, query: "")
        #expect(strengthEx.allSatisfy { $0.equipment != .bodyweight })
        #expect(!enduranceEx.isEmpty)
        #expect(enduranceEx.contains { $0.equipment == .bodyweight })
    }

    @Test func equipmentBadgesCoverAllEquipmentCases() {
        for equipment in Equipment.allCases {
            #expect(LibraryCatalog.equipmentBadge(for: equipment).count == 2)
        }
    }
}
