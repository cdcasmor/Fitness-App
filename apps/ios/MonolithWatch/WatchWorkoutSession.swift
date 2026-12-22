import Foundation
import HealthKit
import Observation
import WatchConnectivity

/// Runs a real watchOS workout (rings, heart rate, Fitness) when the iPhone starts a session:
/// iPhone calls HKHealthStore.startWatchApp(with:) → watchOS launches this app → handle(_:).
/// Heart rate is relayed to the iPhone; the workout ends when the iPhone session ends or on the watch.
@MainActor @Observable
final class WatchWorkoutSession: NSObject {
    static let shared = WatchWorkoutSession()

    private let store = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private(set) var heartRate: Double?
    private(set) var running = false
    private(set) var startedAt: Date?

    func start(_ configuration: HKWorkoutConfiguration) async {
        // Already recording (the phone asked again): just say so.
        if running { report("running"); return }
        guard HKHealthStore.isHealthDataAvailable() else { report("failed", error: "Health isn't available on this watch."); return }
        let read: Set<HKObjectType> = [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned)]
        try? await store.requestAuthorization(toShare: [HKObjectType.workoutType()], read: read)
        do {
            let s = try HKWorkoutSession(healthStore: store, configuration: configuration)
            let b = s.associatedWorkoutBuilder()
            b.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: configuration)
            s.delegate = self
            b.delegate = self
            session = s
            builder = b
            let now = Date()
            s.startActivity(with: now)
            try await b.beginCollection(at: now)
            startedAt = now
            running = true
            report("running")
        } catch {
            running = false
            session = nil
            builder = nil
            report("failed", error: error.localizedDescription)
        }
    }

    func end() async {
        guard running, let session, let builder else { return }
        running = false
        session.end()
        try? await builder.endCollection(at: .now)
        _ = try? await builder.finishWorkout()
        self.session = nil
        self.builder = nil
        heartRate = nil
    }

    fileprivate func publish(heartRate bpm: Double) {
        heartRate = bpm
        guard WCSession.isSupported(), WCSession.default.isReachable else { return }
        WCSession.default.sendMessage(["heartRate": bpm, "at": Date.now.timeIntervalSince1970], replyHandler: nil, errorHandler: nil)
    }

    /// Tells the iPhone whether this watch is recording, so it can say when it isn't (D-79).
    private func report(_ status: String, error: String? = nil) {
        guard WCSession.isSupported() else { return }
        var message: [String: Any] = ["workoutStatus": status]
        if let error { message["error"] = error }
        WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
    }
}

extension WatchWorkoutSession: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState,
                                    from fromState: HKWorkoutSessionState, date: Date) {}
    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: any Error) {}
}

extension WatchWorkoutSession: HKLiveWorkoutBuilderDelegate {
    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}
    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        let hrType = HKQuantityType(.heartRate)
        guard collectedTypes.contains(hrType),
              let bpm = workoutBuilder.statistics(for: hrType)?.mostRecentQuantity()?
                .doubleValue(for: .count().unitDivided(by: .minute())) else { return }
        Task { @MainActor in self.publish(heartRate: bpm) }
    }
}
