import Foundation
import SwiftData
import Testing
@testable import Monolith

/// NSOD stand-in: +2.5 kg, or offline.
private actor FakeNsod: NsodServicing {
    let offline: Bool
    private(set) var asked: [(NsodClient.Context, [NsodClient.Last])] = []
    init(offline: Bool = false) { self.offline = offline }

    func next(context: NsodClient.Context, items: [NsodClient.Last]) async throws -> [NsodClient.Target] {
        asked.append((context, items))
        if offline { throw URLError(.notConnectedToInternet) }
        return items.map {
            NsodClient.Target(exerciseId: $0.exerciseId, sets: $0.sets, repsTarget: $0.reps, loadKg: $0.loadKg + 2.5,
                              rpeTarget: $0.rpeTarget, isDeload: false, rule: "LOAD", reason: "Add 2.5 kg.")
        }
    }
}

/// D-78: a lift done before never starts blank.
@Suite("Weights carry over", .serialized)
@MainActor
struct LoadCarryTests {
    private let container: ModelContainer
    private let context: ModelContext
    private let profile: Profile
    private let now = Date.now

    init() throws {
        container = MonolithApp.makeContainer(inMemory: true)
        context = ModelContext(container)
        profile = Profile(experience: .intermediate, daysPerWeek: 6, timezoneId: "UTC", units: .metric, equipment: Equipment.allCases)
        context.insert(profile)
        context.insert(ProgramTemplate.buildProgram(owned: Set(Equipment.allCases), goal: .hypertrophy, daysPerWeek: 4))
        try context.save()
    }

    private func slot(_ week: Int, _ session: Int, _ order: Int = 0) throws -> PlannedExercise {
        try #require(ProgramStore.slot(week: week, sessionIndex: session, order: order, in: context))
    }

    private func log(_ id: String, daysAgo: Double, week: Int = 1, session: Int = 0, label: String = "Upper A",
                     kg: Double, reps: Int, rpe: Double = 8) -> WorkoutLog {
        let start = now.addingTimeInterval(-daysAgo * 86_400)
        let l = WorkoutLog(sessionLabel: label, weekNumber: week, sessionIndex: session, startedAt: start,
                           endedAt: start.addingTimeInterval(3600),
                           sets: (0..<3).map { LoggedSet(exerciseId: id, setIndex: $0, loadKg: kg, reps: reps, rpe: rpe) })
        context.insert(l)
        return l
    }

    @Test func sameSessionTwiceInAWeekUsesTheTargetSavedForNextWeek() async throws {
        let first = try slot(1, 0), next = try slot(2, 0)
        next.loadKg = 82.5; next.repsTarget = 7; next.reason = "Add 2.5 kg."
        let logs = [log(first.exerciseId, daysAgo: 3, kg: 80, reps: 8)]
        let nsod = FakeNsod()
        await LoadCarry.fill([first], logs: logs, weekStart: now.addingTimeInterval(-4 * 86_400), in: context, profile: profile, client: nsod, now: now)
        #expect(first.loadKg == 82.5)
        #expect(first.repsTarget == 7)
        #expect(first.plannedSets.allSatisfy { $0.targetLoadKg == 82.5 })
        #expect(await nsod.asked.isEmpty) // the number NSOD already gave
    }

    @Test func aFirstVisitThisWeekKeepsItsOwnTarget() async throws {
        let s = try slot(2, 0), next = try slot(3, 0)
        s.loadKg = 80; next.loadKg = 90
        let logs = [log(s.exerciseId, daysAgo: 6, week: 1, kg: 77.5, reps: 8)]
        await LoadCarry.fill([s], logs: logs, weekStart: now.addingTimeInterval(-2 * 86_400), in: context, profile: profile, client: FakeNsod(), now: now)
        #expect(s.loadKg == 80)
    }

    @Test func aLiftDoneInAnotherSessionAsksNsodFromThere() async throws {
        let s = try slot(1, 1)
        let logs = [log(s.exerciseId, daysAgo: 20, session: 3, label: "Old plan", kg: 40, reps: s.repMin),
                    log(s.exerciseId, daysAgo: 4, session: 3, label: "Lower B", kg: 50, reps: s.repMin)]
        let nsod = FakeNsod()
        await LoadCarry.fill([s], logs: logs, weekStart: nil, in: context, profile: profile, client: nsod, now: now)
        #expect(s.loadKg == 52.5)
        #expect(s.reason == "Add 2.5 kg.")
        let asked = await nsod.asked
        #expect(asked.first?.1.first?.loadKg == 50) // the latest one
        #expect(asked.first?.1.first?.repMax == s.repMax) // judged against today's rep range
        #expect(asked.first?.0.weekInMeso == 1)
    }

    @Test func offlineShowsLastTimeUnchanged() async throws {
        let s = try slot(1, 1)
        let logs = [log(s.exerciseId, daysAgo: 4, kg: 50, reps: s.repMin)]
        await LoadCarry.fill([s], logs: logs, weekStart: nil, in: context, profile: profile, client: FakeNsod(offline: true), now: now)
        #expect(s.loadKg == 0) // NSOD didn't answer, so nothing is made up
        LoadCarry.fallback([s], logs: logs, now: now)
        #expect(s.loadKg == 50)
        #expect(s.repsTarget == s.repMin)
        #expect(s.reason.hasPrefix("Same as last time"))
    }

    @Test func aHeavyTripleNeverSetsAHighRepDay() async throws {
        let s = try slot(1, 1)
        s.repMin = 8; s.repMax = 12
        let logs = [log(s.exerciseId, daysAgo: 2, kg: 140, reps: 3)]
        await LoadCarry.fill([s], logs: logs, weekStart: nil, in: context, profile: profile, client: FakeNsod(), now: now)
        LoadCarry.fallback([s], logs: logs, now: now)
        #expect(s.loadKg == 0)
        let note = LoadCarry.sourceNote(for: s, records: logs.map(HistoryMetrics.SessionRecord.init(log:)), units: .metric, now: now)
        #expect(note?.contains("140 kg × 3") == true)
        #expect(note?.hasSuffix("Go lighter for 8–12 reps.") == true)
    }

    @Test func aLiftNeverDoneStaysBlank() async throws {
        let s = try slot(1, 0)
        await LoadCarry.fill([s], logs: [], weekStart: now, in: context, profile: profile, client: FakeNsod(), now: now)
        LoadCarry.fallback([s], logs: [], now: now)
        #expect(s.loadKg == 0)
        #expect(LoadCarry.sourceNote(for: s, records: [], units: .metric, now: now) == nil)
    }

    @Test func theDeloadIsNotCarriedIntoWeekFive() throws {
        let s = try slot(5, 0), deload = try slot(6, 0)
        s.loadKg = 100; deload.loadKg = 85
        let logs = [log(s.exerciseId, daysAgo: 1, week: 5, kg: 100, reps: 8)]
        LoadCarry.carryRepeats([s], logs: logs, weekStart: now.addingTimeInterval(-3 * 86_400), in: context)
        #expect(s.loadKg == 100)
    }

    @Test func aTypedWeightIsNeverReplaced() async throws {
        let s = try slot(1, 1)
        let logs = [log(s.exerciseId, daysAgo: 4, kg: 50, reps: s.repMin)]
        let model = ActiveSessionModel(label: "Lower A", planned: [s], soreness: .none, mobility: false)
        model.exercises[0].sets[0].load = "60"
        await LoadCarry.fill([s], logs: logs, weekStart: nil, in: context, profile: profile, client: FakeNsod(), now: now)
        #expect(model.exercises[0].sets[0].load == "60")
    }

    @Test func setTimesAreStampedSavedAndSurviveARelaunch() throws {
        let s = try slot(1, 0)
        let model = ActiveSessionModel(label: "Upper A", planned: [s], soreness: .none, mobility: false, weekNumber: 1, sessionIndex: 0)
        model.exercises[0].sets[0].load = "80"
        model.exercises[0].sets[0].done = true
        model.exercises[0].sets[1].done = true
        model.exercises[0].sets[1].done = false
        #expect(model.setTimes.map(\.setIndex) == [0])

        let snap = model.makeSnapshot(accumulatedRestSeconds: 0, restEnds: nil, expandedExerciseId: nil)
        let restored = try #require(ActiveSessionModel.restore(from: snap, planned: [s]))
        #expect(restored.setTimes == model.setTimes)

        let file = FileManager.default.temporaryDirectory.appendingPathComponent("set-times-\(UUID().uuidString).json")
        let id = UUID()
        SetTimesStore(url: file).save(model.setTimes, for: id)
        #expect(SetTimesStore(url: file).times(for: id) == model.setTimes)
        #expect(SetTimesStore(url: file).times(for: UUID()).isEmpty)
    }
}
