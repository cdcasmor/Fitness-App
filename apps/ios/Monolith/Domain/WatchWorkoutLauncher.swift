import Foundation
import HealthKit
import WatchConnectivity

/// Starts the same kind of workout on Apple Watch when a session starts on iPhone
/// (Cesar, 15–16 Dec). watchOS opens MONOLITH on the watch, which runs an HKWorkoutSession
/// (rings, heart rate, saved to Fitness). No-op without a paired watch that has the app.
@MainActor
enum WatchWorkoutLauncher {
    /// True when the watch will record the workout, so the iPhone must not save a second copy.
    static var watchRecords: Bool {
        Wearable.current == .appleWatch && WCSession.isSupported() && WCSession.default.activationState == .activated
            && WCSession.default.isPaired && WCSession.default.isWatchAppInstalled
    }

    static func start(_ activity: HKWorkoutActivityType) {
        WatchSessionBridge.shared.activateIfNeeded()
        // D-57: a Fitbit can't be started from here; it records through Google Health instead.
        guard HKHealthStore.isHealthDataAvailable(), watchRecords else { return }
        let config = HKWorkoutConfiguration()
        config.activityType = activity
        config.locationType = activity == .running || activity == .cycling ? .outdoor : .indoor
        if activity == .swimming { config.swimmingLocationType = .pool; config.lapLength = HKQuantity(unit: .meter(), doubleValue: 25) }
        HKHealthStore().startWatchApp(with: config) { _, _ in }
    }
}
