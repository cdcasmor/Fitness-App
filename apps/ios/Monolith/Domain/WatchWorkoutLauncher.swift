import Foundation
import HealthKit
import WatchConnectivity

/// Starts the same kind of workout on Apple Watch when a session starts on iPhone
/// (owner, 15–16 Dec). watchOS opens Monolith on the watch, which runs an HKWorkoutSession
/// (rings, heart rate, saved to Fitness). No-op without a paired watch that has the app.
@MainActor
enum WatchWorkoutLauncher {
    /// True when the watch will record the workout, so the iPhone must not save a second copy.
    static var watchRecords: Bool {
        Wearable.current == .appleWatch && WCSession.isSupported() && WCSession.default.activationState == .activated
            && WCSession.default.isPaired && WCSession.default.isWatchAppInstalled
    }

    /// Watch link state for the Wearable screen ("Watch app installed" etc.).
    static var statusText: String {
        guard WCSession.isSupported() else { return "This iPhone can't pair with an Apple Watch." }
        let s = WCSession.default
        guard s.activationState == .activated else { return "Connecting to your Apple Watch…" }
        guard s.isPaired else { return "No Apple Watch paired with this iPhone." }
        return s.isWatchAppInstalled ? "Monolith is installed on your Apple Watch."
            : "Monolith isn't on your Apple Watch yet: open the Watch app on iPhone → Monolith → Install."
    }

    /// Last start error, shown on the Wearable screen to explain a watch that didn't start.
    static private(set) var lastStartError: String?

    private static var requestedAt: Date?

    /// Why the watch isn't recording the current workout, if it isn't (D-79).
    static func problem(now: Date = .now) -> WatchStart.Problem? {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return nil }
        let session = WCSession.default, bridge = WatchSessionBridge.shared
        return WatchStart.problem(usesWatch: Wearable.current == .appleWatch, isPaired: session.isPaired,
                                  isInstalled: session.isWatchAppInstalled, requestedAt: requestedAt,
                                  confirmed: bridge.watchRecording, error: bridge.watchError ?? lastStartError, now: now)
    }

    static func start(_ activity: HKWorkoutActivityType) {
        WatchSessionBridge.shared.activateIfNeeded()
        WatchSessionBridge.shared.resetWatchStatus()
        lastStartError = nil
        requestedAt = .now
        // D-57: a Fitbit can't be started from here; it records through Google Health instead.
        // Don't wait on the WatchConnectivity link (tester bug, 17 Dec): it was only opened here, so it was
        // never "activated" yet on the first workout and the watch was silently skipped. startWatchApp
        // works without it and fails harmlessly with no watch.
        guard HKHealthStore.isHealthDataAvailable(), Wearable.current == .appleWatch else { return }
        let config = HKWorkoutConfiguration()
        config.activityType = activity
        config.locationType = activity == .running || activity == .cycling ? .outdoor : .indoor
        if activity == .swimming { config.swimmingLocationType = .pool; config.lapLength = HKQuantity(unit: .meter(), doubleValue: 25) }
        HKHealthStore().startWatchApp(with: config) { _, error in
            let message = error?.localizedDescription
            Task { @MainActor in lastStartError = message }
        }
    }
}
