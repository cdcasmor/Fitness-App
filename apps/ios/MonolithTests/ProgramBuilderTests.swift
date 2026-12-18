import Foundation
import Testing
@testable import Monolith

/// Tester bug (17 Dec): an AI "Upper / Lower" program showed template names ("LOWER B"), upper and lower
/// exercises mixed, and each exercise twice. The AI program is now stored as designed.
@Suite("A: AI program stored as designed")
struct ProgramBuilderTests {
    private func slot(_ o: Int, _ b: Int, _ id: String) -> AiProgramClient.ExerciseSlot {
        .init(order: o, block: b, exerciseId: id, sets: b == 3 ? 2 : 3, repMin: b == 1 ? 3 : 8, repMax: b == 1 ? 6 : 12,
              repsTarget: b == 1 ? 3 : 8, loadKg: 0, rpeTarget: 8.5, reason: "Enter your working weight.")
    }

    private var response: AiProgramClient.ProgramResponse {
        .init(seed: 1, split: "Upper / Lower", periodization: "linear", weeks: 6, rationale: "Test.", sessions: [
            .init(sessionIndex: 0, label: "Upper 1", exercises: [
                slot(0, 1, "ohp_bb"), slot(1, 1, "pullup"), slot(2, 2, "bench_db"),
                slot(3, 2, "pulldown"), slot(4, 3, "lateral_db"), slot(5, 3, "pushdown")
            ]),
            .init(sessionIndex: 1, label: "Lower 1", exercises: [
                slot(0, 1, "squat_bb"), slot(1, 2, "rdl_bb"), slot(2, 3, "calf_m"), slot(3, 9, "not_in_catalog")
            ])
        ])
    }

    private let gym: Set<Equipment> = Set(Equipment.allCases)

    @Test func keepsTheProgramsOwnNamesAndExercisesInEveryWeek() throws {
        let program = try #require(ProgramBuilder.build(from: response, owned: gym, goal: .hypertrophy,
                                                        daysPerWeek: 2, sessionLengthMin: 60))
        #expect(program.weeks.count == 6)
        for week in program.weeks {
            #expect(week.sortedDays.map(\.label) == ["UPPER 1", "LOWER 1"])
            let upper = week.sortedDays[0].sortedExercises.map(\.exerciseId)
            #expect(upper == ["ohp_bb", "pullup", "bench_db", "lateral_db", "pushdown"], "pulldown dropped: same pattern as pull-up")
            #expect(Set(upper).count == upper.count, "no duplicates")
            #expect(week.sortedDays[1].sortedExercises.map(\.exerciseId) == ["squat_bb", "rdl_bb", "calf_m"])
            #expect(week.sortedDays.flatMap(\.exercises).allSatisfy { $0.weekNumber == week.weekNumber })
        }
        #expect(program.weeks.filter(\.isDeload).map(\.weekNumber) == [6])
    }

    @Test func capsSessionsToTheirLength() throws {
        let program = try #require(ProgramBuilder.build(from: response, owned: gym, goal: .hypertrophy,
                                                        daysPerWeek: 2, sessionLengthMin: 30))
        let upper = program.weeks[0].sortedDays[0].sortedExercises
        #expect(upper.count == 4)
        #expect(upper.first?.block == 1)
    }

    @Test func swapsExercisesTheLifterHasNoEquipmentFor() throws {
        let program = try #require(ProgramBuilder.build(from: response, owned: [.dumbbell, .bodyweight], goal: .hypertrophy,
                                                        daysPerWeek: 2, sessionLengthMin: 60))
        let ids = program.weeks[0].sortedDays.flatMap(\.sortedExercises).map(\.exerciseId)
        #expect(!ids.contains("ohp_bb") && !ids.contains("squat_bb"))
    }

    @Test func storesTheAiSplitAndWhyItFits() throws {
        var r = response
        r.splitType = "upper_lower"
        r.whyItFits = ["One.", "Two.", "Three.", "Four.", "Five."]
        let program = try #require(ProgramBuilder.build(from: r, owned: gym, goal: .hypertrophy, daysPerWeek: 2, sessionLengthMin: 60))
        #expect(program.splitType == "upper_lower")
        #expect(program.whyItFits.count == 4)
        r.splitType = "made_up"
        let other = try #require(ProgramBuilder.build(from: r, owned: gym, goal: .hypertrophy, daysPerWeek: 2, sessionLengthMin: 60))
        #expect(other.splitType == nil, "unknown split types are dropped, the overview infers instead")
    }

    @Test func oldWorkerResponsesStillDecode() throws {
        let json = #"{"seed":1,"split":"X","periodization":"linear","weeks":6,"rationale":"x","sessions":[]}"#
        let decoded = try JSONDecoder().decode(AiProgramClient.ProgramResponse.self, from: Data(json.utf8))
        #expect(decoded.splitType == nil && decoded.whyItFits == nil)
    }

    @Test func emptyOrUnusableProgramsReturnNil() {
        let bad = AiProgramClient.ProgramResponse(seed: 1, split: "X", periodization: "linear", weeks: 6, rationale: "x",
                                                  sessions: [.init(sessionIndex: 0, label: "A", exercises: [slot(0, 1, "nope")])])
        #expect(ProgramBuilder.build(from: bad, owned: gym, goal: .strength, daysPerWeek: 3, sessionLengthMin: 60) == nil)
    }

    @Test func scheduleCarriesNamesAndFallsBackToTemplate() throws {
        let defaults = try #require(UserDefaults(suiteName: "test.schedule.\(UUID().uuidString)"))
        #expect(ProgramSchedule.sessions(defaults).map(\.label) == ProgramTemplate.sessions.map(\.label))
        let program = try #require(ProgramBuilder.build(from: response, owned: gym, goal: .hypertrophy,
                                                        daysPerWeek: 2, sessionLengthMin: 60))
        ProgramSchedule.save(ProgramBuilder.schedule(of: program), to: defaults)
        let saved = ProgramSchedule.sessions(defaults)
        #expect(saved.map(\.label) == ["UPPER 1", "LOWER 1"])
        #expect(saved[0].block(at: 0) == 1)
    }

    @Test func guardsMatchTheServerRules() {
        let items: [(block: Int, exerciseId: String)] = [(1, "bench_bb"), (1, "squat_bb"), (2, "incline_db"), (2, "leg_press")]
        #expect(ProgramGuards.keep(items, sessionLengthMin: 60) == [0, 1, 2, 3])
        #expect([30, 45, 60, 75, 120].map { ProgramGuards.maxExercises(sessionLengthMin: $0) } == [4, 5, 6, 7, 8])
    }
}
