import Foundation
import SwiftData
import Testing
@testable import Monolith

private actor StubNsodClient: NsodServicing {
    enum Mode: Sendable {
        case succeed(loadDelta: Double, repDelta: Int, rule: String, reason: String)
        case deload
        case fail
    }

    private(set) var calls: [(NsodClient.Context, [NsodClient.Last])] = []
    private var mode: Mode

    init(mode: Mode) { self.mode = mode }
    func setMode(_ newMode: Mode) { mode = newMode }

    func next(context: NsodClient.Context, items: [NsodClient.Last]) async throws -> [NsodClient.Target] {
        calls.append((context, items))
        switch mode {
        case .fail:
            throw URLError(.notConnectedToInternet)
        case .deload:
            return items.map { item in
                NsodClient.Target(
                    exerciseId: item.exerciseId,
                    sets: item.sets,
                    repsTarget: item.reps,
                    loadKg: (item.loadKg * 0.85).rounded(),
                    rpeTarget: item.rpeTarget,
                    isDeload: true,
                    rule: "DELOAD_WEEK",
                    reason: "Deload week: -15% load."
                )
            }
        case let .succeed(loadDelta, repDelta, rule, reason):
            return items.map { item in
                NsodClient.Target(
                    exerciseId: item.exerciseId,
                    sets: item.sets,
                    repsTarget: min(item.repMax, item.reps + repDelta),
                    loadKg: item.loadKg + loadDelta,
                    rpeTarget: item.rpeTarget,
                    isDeload: context.isDeloadWeek,
                    rule: rule,
                    reason: reason
                )
            }
        }
    }
}

@MainActor
private func makeTestContext() throws -> (ModelContainer, ModelContext, Profile) {
    let schema = Schema([
        Profile.self, TrainingProgram.self, ProgramWeek.self, ProgramDay.self,
        PlannedExercise.self, PendingNsodSync.self, WorkoutLog.self, FoodEntry.self
    ])
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: schema, configurations: config)
    let context = ModelContext(container)
    let profile = Profile(experience: .intermediate, daysPerWeek: 4, timezoneId: "UTC",
                          units: .metric, equipment: Equipment.allCases)
    context.insert(profile)
    let program = ProgramTemplate.buildProgram(owned: Set(Equipment.allCases), goal: .hypertrophy, daysPerWeek: 4)
    context.insert(program)
    try context.save()
    return (container, context, profile)
}

@Suite("C1 Program Persistence & Week Progression")
@MainActor
struct ProgramProgressionTests {
    @Test func sixWeekHierarchyPersistsWithPlannedSetsAndDeload() throws {
        let (_, context, _) = try makeTestContext()
        let programs = try context.fetch(FetchDescriptor<TrainingProgram>())
        #expect(programs.count == 1)
        let weeks = programs[0].sortedWeeks
        #expect(weeks.count == 6)
        #expect(weeks.map(\.weekNumber) == [1, 2, 3, 4, 5, 6])
        #expect(weeks.filter(\.isDeload).map(\.weekNumber) == [6])
        let day1 = try #require(weeks[0].sortedDays.first)
        #expect(day1.label == "UPPER A")
        let firstEx = try #require(day1.sortedExercises.first)
        #expect(firstEx.plannedSets.count == firstEx.sets)
    }

    @Test func finishingDay1Week1SavesSetsAndUpdatesWeek2Targets() async throws {
        let (_, context, profile) = try makeTestContext()
        let week1Slot = try #require(ProgramStore.slot(week: 1, sessionIndex: 0, order: 0, in: context))
        let week2Slot = try #require(ProgramStore.slot(week: 2, sessionIndex: 0, order: 0, in: context))
        #expect(week2Slot.loadKg == 0)

        let session = ActiveSessionModel(label: "UPPER A", planned: [week1Slot], soreness: .none,
                                         mobility: false, weekNumber: 1, sessionIndex: 0)
        for idx in session.exercises[0].sets.indices {
            session.exercises[0].sets[idx].load = "80"
            session.exercises[0].sets[idx].reps = "6"
            session.exercises[0].sets[idx].rpe = 8.0
            session.exercises[0].sets[idx].done = true
        }

        let stub = StubNsodClient(mode: .succeed(loadDelta: 2.5, repDelta: 0, rule: "LOAD", reason: "Add 2.5 kg."))
        let results = await WorkoutFinisher.finish(
            model: session, profile: profile, answers: PostCheckInAnswers(), client: stub
        )

        #expect(results.count == 1)
        #expect(profile.completedSessions == 1)
        let logs = try context.fetch(FetchDescriptor<WorkoutLog>())
        #expect(logs.count == 1)
        #expect(logs[0].sets.count == week1Slot.sets)
        #expect(logs[0].weekNumber == 1)

        // Week 2 target visibly updated while Week 1 keeps its original record.
        #expect(week2Slot.loadKg == 82.5)
        #expect(week2Slot.plannedSets.allSatisfy { $0.targetLoadKg == 82.5 })
        #expect(week1Slot.loadKg == 0)

        let calls = await stub.calls
        #expect(calls.count == 1)
        #expect(calls[0].0.weekInMeso == 2)
        #expect(calls[0].0.isDeloadWeek == false)
    }

    @Test func finishingWeek5SetsWeek6DeloadFlag() async throws {
        let (_, context, profile) = try makeTestContext()
        let week5Slot = try #require(ProgramStore.slot(week: 5, sessionIndex: 0, order: 0, in: context))
        let week6Slot = try #require(ProgramStore.slot(week: 6, sessionIndex: 0, order: 0, in: context))

        let session = ActiveSessionModel(label: "UPPER A", planned: [week5Slot], soreness: .none,
                                         mobility: false, weekNumber: 5, sessionIndex: 0)
        session.exercises[0].sets[0].load = "100"
        session.exercises[0].sets[0].reps = "5"
        session.exercises[0].sets[0].rpe = 8.5
        session.exercises[0].sets[0].done = true

        let stub = StubNsodClient(mode: .deload)
        _ = await WorkoutFinisher.finish(model: session, profile: profile, answers: PostCheckInAnswers(), client: stub)

        let calls = await stub.calls
        #expect(calls.first?.0.weekInMeso == 6)
        #expect(calls.first?.0.isDeloadWeek == true)
        #expect(week6Slot.loadKg == 85)
    }

    @Test func offlineFinishQueuesAndFlushesOnNextLaunch() async throws {
        let (_, context, profile) = try makeTestContext()
        let week1Slot = try #require(ProgramStore.slot(week: 1, sessionIndex: 0, order: 0, in: context))
        let week2Slot = try #require(ProgramStore.slot(week: 2, sessionIndex: 0, order: 0, in: context))

        let session = ActiveSessionModel(label: "UPPER A", planned: [week1Slot], soreness: .none,
                                         mobility: false, weekNumber: 1, sessionIndex: 0)
        session.exercises[0].sets[0].load = "80"
        session.exercises[0].sets[0].reps = "5"
        session.exercises[0].sets[0].rpe = 8.0
        session.exercises[0].sets[0].done = true

        let stub = StubNsodClient(mode: .fail)
        _ = await WorkoutFinisher.finish(model: session, profile: profile, answers: PostCheckInAnswers(), client: stub)

        #expect(profile.completedSessions == 1)
        let queued = try context.fetch(FetchDescriptor<PendingNsodSync>())
        #expect(queued.count == 1)
        #expect(week2Slot.reason.contains("Queued"))

        // Back online on next launch: flush applies target and empties queue.
        await stub.setMode(.succeed(loadDelta: 0, repDelta: 1, rule: "REP", reason: "Add 1 rep."))
        let flushed = await ProgramStore.flushPendingSyncs(in: context, client: stub)
        #expect(flushed == 1)
        #expect(try context.fetch(FetchDescriptor<PendingNsodSync>()).isEmpty)
        #expect(week2Slot.repsTarget == 6)
        #expect(week2Slot.reason == "Add 1 rep.")
    }
}
