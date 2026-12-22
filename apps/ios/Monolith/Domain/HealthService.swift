import Foundation
import HealthKit
import Observation

/// F-03: reads the 5 HealthKit types (read-only), aggregates to daily scalars, computes readiness
/// with `Readiness` (pure). Also saves guided workouts so they show in Apple Fitness / Health.
/// Nothing leaves the device; denying any permission never blocks training (AC1).
@MainActor @Observable
final class HealthService {
    static let shared = HealthService()

    private let store = HKHealthStore()
    private let defaults = UserDefaults.standard
    private(set) var result: Readiness.Result?
    private(set) var hrvToday: Double?
    private(set) var sleepMinutesToday: Double?
    private(set) var loadToday: Double?
    private(set) var calibrationDays = 0
    /// M3: HealthKit anchored-query HR fallback during an active workout (nil when no fresh sample).
    private(set) var liveHeartRate: HeartRateReading?
    @ObservationIgnored private var liveHrQuery: HKAnchoredObjectQuery?

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    private(set) var connectedAt = UserDefaults.standard.object(forKey: "health.connectedAt") as? Date
    var isConnected: Bool { connectedAt != nil }
    private var readinessDays: Int {
        guard let start = connectedAt else { return 0 }
        return Calendar.current.dateComponents([.day], from: start, to: .now).day ?? 0
    }

    private var readTypes: Set<HKObjectType> {
        [HKCategoryType(.sleepAnalysis), HKQuantityType(.heartRateVariabilitySDNN),
         HKQuantityType(.restingHeartRate), HKQuantityType(.stepCount), HKObjectType.workoutType(),
         HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned)]
    }

    func connect() async {
        guard isAvailable else { return }
        do {
            try await store.requestAuthorization(toShare: [HKObjectType.workoutType()], read: readTypes)
            if connectedAt == nil {
                connectedAt = .now
                defaults.set(Date.now, forKey: "health.connectedAt")
            }
        } catch {
            return
        }
    }

    /// `sessionRpe`: average RPE per logged session, oldest first. `logged`: MONOLITH session intervals.
    func refresh(sessionRpe: [Double], logged: [DateInterval]) async {
        guard isAvailable, isConnected else { return }
        let cal = Calendar.current
        let now = Date.now
        let from = cal.date(byAdding: .day, value: -(Readiness.baselineWindow + 2), to: cal.startOfDay(for: now)) ?? now
        let range = HKQuery.predicateForSamples(withStart: from, end: now)

        let hrv = (try? await quantitySamples(.heartRateVariabilitySDNN, range)) ?? []
        let rhr = (try? await quantitySamples(.restingHeartRate, range)) ?? []
        let sleep = (try? await sleepSamples(range)) ?? []
        let steps = (try? await dailySteps(from: from, to: now)) ?? [:]
        let workouts = (try? await workoutSamples(range)) ?? []

        let hrvByDay = average(hrv.map { (ReadinessInputs.dayKey($0.startDate), $0.quantity.doubleValue(for: .secondUnit(with: .milli))) })
        let rhrByDay = average(rhr.map { (cal.startOfDay(for: $0.startDate), $0.quantity.doubleValue(for: .count().unitDivided(by: .minute()))) })
        let sleepByDay = Dictionary(grouping: sleep) { ReadinessInputs.dayKey($0.startDate) }
            .mapValues { ReadinessInputs.mergedMinutes($0.map { DateInterval(start: $0.startDate, end: $0.endDate) }) }
        let bundle = Bundle.main.bundleIdentifier
        var loadByDay: [Date: Double] = [:]
        for day in steps.keys {
            let next = cal.date(byAdding: .day, value: 1, to: day) ?? day
            let dayWorkouts = workouts.filter { $0.startDate >= day && $0.startDate < next }
                .map { (interval: DateInterval(start: $0.startDate, end: $0.endDate), isOwn: $0.sourceRevision.source.bundleIdentifier == bundle) }
            let prev = cal.date(byAdding: .day, value: -1, to: day) ?? day
            loadByDay[day] = ReadinessInputs.acuteLoad(
                externalMin: ReadinessInputs.externalMinutes(dayWorkouts, logged: logged), stepsPrevDay: steps[prev] ?? 0)
        }

        let hoursSince = { (d: Date?) in d.map { now.timeIntervalSince($0) / 3600 } ?? 999 }
        var input: [Readiness.Signal: Readiness.SignalInput] = [
            .hrv: ReadinessInputs.signal(hrvByDay, today: now, ageHours: hoursSince(hrv.last?.endDate)),
            .rhr: ReadinessInputs.signal(rhrByDay, today: now, ageHours: hoursSince(rhr.last?.endDate)),
            .sleep: ReadinessInputs.signal(sleepByDay, today: now),
            .load: ReadinessInputs.signal(loadByDay, today: now),
        ]
        if let rpe = ReadinessInputs.rpeSignal(sessionAverages: sessionRpe) { input[.rpe] = rpe }

        hrvToday = input[.hrv]?.today
        sleepMinutesToday = input[.sleep]?.today
        loadToday = input[.load]?.today
        calibrationDays = min(input[.hrv]?.baseline.count ?? 0, input[.sleep]?.baseline.count ?? 0)
        result = Readiness.compute(input, readinessDays: readinessDays)
        // D-56: keep a short daily history for the coaching rules.
        for (day, count) in steps { DailySignalStore.shared.record(day, steps: Int(count)) }
        for (day, minutes) in sleepByDay { DailySignalStore.shared.record(day, sleepMinutes: minutes) }
        if let score = result?.score { DailySignalStore.shared.record(now, readiness: score) }
    }

    /// R4-1: a finished guided session is written to Health with the matching activity type.
    func saveWorkout(protocolId: String, start: Date, end: Date) async {
        guard isAvailable, isConnected, store.authorizationStatus(for: .workoutType()) == .sharingAuthorized else { return }
        let config = HKWorkoutConfiguration()
        config.activityType = Self.activityType(forProtocolId: protocolId)
        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())
        do {
            try await builder.beginCollection(at: start)
            try await builder.endCollection(at: end)
            _ = try await builder.finishWorkout()
        } catch {
            return
        }
    }

    /// Heart rate and calories recorded (by the watch) during a session, for the summary screen.
    struct SessionStats: Equatable, Sendable { var avgHR: Int?; var maxHR: Int?; var activeKcal: Int? }

    func sessionStats(start: Date, end: Date) async -> SessionStats {
        guard isAvailable else { return SessionStats() }
        let p = HKQuery.predicateForSamples(withStart: start, end: end)
        func stat(_ id: HKQuantityTypeIdentifier, _ opt: HKStatisticsOptions) async -> HKStatistics? {
            let d = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: HKQuantityType(id), predicate: p), options: opt)
            return try? await d.result(for: store)
        }
        let bpm = HKUnit.count().unitDivided(by: .minute())
        let hr = await stat(.heartRate, [.discreteAverage, .discreteMax])
        let kcal = await stat(.activeEnergyBurned, .cumulativeSum)
        return SessionStats(
            avgHR: hr?.averageQuantity().map { Int($0.doubleValue(for: bpm)) },
            maxHR: hr?.maximumQuantity().map { Int($0.doubleValue(for: bpm)) },
            activeKcal: kcal?.sumQuantity().map { Int($0.doubleValue(for: .kilocalorie())) })
    }

    /// M3: streams recent HealthKit heart-rate samples as a fallback when WatchConnectivity HR is absent.
    func startLiveHeartRate(since start: Date) {
        stopLiveHeartRate()
        guard isAvailable, isConnected else { return }
        let type = HKQuantityType(.heartRate)
        let predicate = HKQuery.predicateForSamples(withStart: start.addingTimeInterval(-300), end: nil)
        let handler: @Sendable (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, (any Error)?) -> Void = { [weak self] _, samples, _, _, _ in
            guard let latest = (samples as? [HKQuantitySample])?.max(by: { $0.endDate < $1.endDate }) else { return }
            let bpm = latest.quantity.doubleValue(for: .count().unitDivided(by: .minute()))
            let reading = HeartRateReading(bpm: bpm, at: latest.endDate)
            Task { @MainActor in self?.liveHeartRate = LiveHeartRate.newest(self?.liveHeartRate, reading) }
        }
        let q = HKAnchoredObjectQuery(type: type, predicate: predicate, anchor: nil, limit: HKObjectQueryNoLimit, resultsHandler: handler)
        q.updateHandler = handler
        liveHrQuery = q
        store.execute(q)
    }

    func stopLiveHeartRate() {
        if let q = liveHrQuery { store.stop(q) }
        liveHrQuery = nil
        liveHeartRate = nil
    }

    /// Today's step count (shown on the dashboard).
    func stepsToday() async -> Int? {
        guard isAvailable, isConnected else { return nil }
        let p = HKQuery.predicateForSamples(withStart: Calendar.current.startOfDay(for: .now), end: .now)
        let d = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: HKQuantityType(.stepCount), predicate: p), options: .cumulativeSum)
        return (try? await d.result(for: store))?.sumQuantity().map { Int($0.doubleValue(for: .count())) }
    }

    nonisolated static func activityType(forProtocolId id: String) -> HKWorkoutActivityType {
        switch id {
        case "alt_boxing": .boxing
        case "alt_hiit", "alt_hyrox": .highIntensityIntervalTraining
        case "alt_run_easy", "alt_run_intervals": .running
        case "alt_cycle": .cycling
        case "alt_row": .rowing
        case "alt_swim": .swimming
        case "alt_pilates": .pilates
        case "alt_calisthenics", "alt_kettlebell": .functionalStrengthTraining
        default: .mixedCardio
        }
    }

    private func average(_ pairs: [(Date, Double)]) -> [Date: Double] {
        Dictionary(grouping: pairs, by: \.0).mapValues { $0.map(\.1).reduce(0, +) / Double($0.count) }
    }

    private func quantitySamples(_ id: HKQuantityTypeIdentifier, _ p: NSPredicate) async throws -> [HKQuantitySample] {
        let d = HKSampleQueryDescriptor(predicates: [.quantitySample(type: HKQuantityType(id), predicate: p)],
                                        sortDescriptors: [SortDescriptor(\.startDate)])
        return try await d.result(for: store)
    }

    private func sleepSamples(_ p: NSPredicate) async throws -> [HKCategorySample] {
        let asleep = HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue)
        let d = HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: p)],
                                        sortDescriptors: [SortDescriptor(\.startDate)])
        return try await d.result(for: store).filter { asleep.contains($0.value) }
    }

    private func workoutSamples(_ p: NSPredicate) async throws -> [HKWorkout] {
        let d = HKSampleQueryDescriptor(predicates: [.workout(p)], sortDescriptors: [SortDescriptor(\.startDate)])
        return try await d.result(for: store)
    }

    private func dailySteps(from: Date, to: Date) async throws -> [Date: Double] {
        let d = HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: HKQuantityType(.stepCount), predicate: HKQuery.predicateForSamples(withStart: from, end: to)),
            options: .cumulativeSum, anchorDate: Calendar.current.startOfDay(for: from), intervalComponents: DateComponents(day: 1))
        let stats = try await d.result(for: store).statistics()
        return Dictionary(stats.map { ($0.startDate, $0.sumQuantity()?.doubleValue(for: .count()) ?? 0) }) { a, _ in a }
    }
}
