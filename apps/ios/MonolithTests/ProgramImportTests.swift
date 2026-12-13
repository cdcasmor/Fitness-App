import Foundation
import SwiftData
import Testing
@testable import Monolith

@Suite("P1 Program Import")
struct ProgramImportTests {
    private static let sampleJson = """
    {
      "split": "Upper / Lower Custom",
      "periodization": "double_progression",
      "weeks": 6,
      "rationale": "Imported 2-day upper/lower split with NSOD baseline loads.",
      "unresolvedCount": 1,
      "sessions": [
        {
          "sessionIndex": 0,
          "label": "UPPER A",
          "exercises": [
            {
              "order": 0,
              "block": 1,
              "rawName": "Barbell Bench Press",
              "exerciseId": "bench_bb",
              "matchedFromCatalog": true,
              "alternatives": [],
              "sets": 3,
              "repMin": 3,
              "repMax": 6,
              "repsTarget": 5,
              "loadKg": 60,
              "rpeTarget": 8.5,
              "reason": "NSOD starting target"
            }
          ]
        },
        {
          "sessionIndex": 1,
          "label": "LOWER A",
          "exercises": [
            {
              "order": 0,
              "block": 2,
              "rawName": "Rear Foot Elevated Bulgarian Split Squat",
              "exerciseId": "split_squat_db",
              "matchedFromCatalog": false,
              "alternatives": ["squat_bb", "leg_press", "goblet_db"],
              "sets": 3,
              "repMin": 8,
              "repMax": 12,
              "repsTarget": 10,
              "loadKg": 40,
              "rpeTarget": 8.5,
              "reason": "NSOD starting target"
            }
          ]
        }
      ]
    }
    """

    @Test("Signed-out parse fails immediately with AiAuthError.signedOut")
    func parseRequiresAuth() async {
        let client = AiProgramImportClient(tokenProvider: { nil })
        let req = AiProgramImportClient.Request(
            text: "Day 1: Bench Press, Barbell Row",
            mediaBase64: nil,
            mimeType: nil,
            goal: "hypertrophy",
            experience: "intermediate",
            equipment: ["barbell", "dumbbell"]
        )
        await #expect(throws: AiAuthError.signedOut) {
            _ = try await client.parse(request: req)
        }
    }

    @Test("Decodes response, tracks unconfirmed closest matches, and requires explicit confirmation")
    func editableDraftTracksUnconfirmedMatches() throws {
        let data = try #require(Self.sampleJson.data(using: .utf8))
        let response = try JSONDecoder().decode(AiProgramImportClient.Response.self, from: data)
        var draft = AiProgramImportClient.EditableImport(from: response)

        #expect(draft.sessions.count == 2)
        #expect(draft.unconfirmedCount == 1)
        #expect(draft.sessions[0].exercises[0].confirmed == true)
        #expect(draft.sessions[1].exercises[0].confirmed == false)
        #expect(draft.sessions[1].exercises[0].alternatives.contains("leg_press"))

        // User swaps closest match to leg_press and confirms
        draft.sessions[1].exercises[0].exerciseId = "leg_press"
        draft.sessions[1].exercises[0].confirmed = true
        #expect(draft.unconfirmedCount == 0)
    }

    @MainActor
    @Test("buildSixWeekProgram creates 6 weeks with Week 6 deload and only persists when explicitly saved")
    func buildProgramAndExplicitSave() throws {
        let data = try #require(Self.sampleJson.data(using: .utf8))
        let response = try JSONDecoder().decode(AiProgramImportClient.Response.self, from: data)
        var draft = AiProgramImportClient.EditableImport(from: response)
        draft.sessions[1].exercises[0].exerciseId = "leg_press"
        draft.sessions[1].exercises[0].confirmed = true

        let schema = Schema([
            Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self,
            PlannedExercise.self, PendingNsodSync.self, WorkoutLog.self, FoodEntry.self, CustomFood.self,
        ])
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext

        // Building the preview program does NOT save anything to SwiftData
        let built = AiProgramImportClient.buildSixWeekProgram(from: draft, goal: .hypertrophy)
        #expect((try context.fetch(FetchDescriptor<TrainingProgram>())).isEmpty)
        #expect(built.weeks.count == 6)
        #expect(built.daysPerWeek == 2)

        let week1 = try #require(built.sortedWeeks.first)
        let week6 = try #require(built.sortedWeeks.last)
        #expect(week1.isDeload == false)
        #expect(week6.isDeload == true)

        let week1Lower = try #require(week1.sortedDays.last?.sortedExercises.first)
        let week6Lower = try #require(week6.sortedDays.last?.sortedExercises.first)
        #expect(week1Lower.exerciseId == "leg_press")
        #expect(week1Lower.loadKg == 40)
        #expect(week1Lower.sets == 3)
        #expect(week6Lower.loadKg == 35) // 40 * 0.9 = 36 -> rounded to 2.5 kg = 35
        #expect(week6Lower.sets == 2)    // 3 * 0.6 = 1.8 -> 2
        #expect(week6Lower.rpeTarget == 7.0)

        // Persists only on explicit replaceProgram call
        ProgramStore.replaceProgram(with: built, in: context)
        let stored = try context.fetch(FetchDescriptor<TrainingProgram>())
        #expect(stored.count == 1)
        #expect(stored.first?.name == "UPPER / LOWER CUSTOM")
    }
}
