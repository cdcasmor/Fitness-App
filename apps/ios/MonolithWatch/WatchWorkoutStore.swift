import Foundation
import Observation
import WatchConnectivity

/// Sendable value snapshot decoded from WatchConnectivity dictionaries (Swift 6 safe).
struct WatchPayload: Sendable {
    let workoutLabel: String
    let exerciseName: String
    let setNumber: Int
    let totalSets: Int
    let targetSummary: String
    let restEndsEpoch: Double?
    let isActive: Bool

    init?(dictionary: [String: Any]) {
        guard let label = dictionary["workoutLabel"] as? String,
              let exercise = dictionary["exerciseName"] as? String,
              let setNum = dictionary["setNumber"] as? Int,
              let total = dictionary["totalSets"] as? Int,
              let summary = dictionary["targetSummary"] as? String,
              let active = dictionary["isActive"] as? Bool else {
            return nil
        }
        self.workoutLabel = label
        self.exerciseName = exercise
        self.setNumber = setNum
        self.totalSets = total
        self.targetSummary = summary
        self.restEndsEpoch = dictionary["restEndsEpoch"] as? Double
        self.isActive = active
    }
}

/// watchOS workout snapshot & WatchConnectivity sync store (W1).
@Observable
@MainActor
final class WatchWorkoutStore: NSObject {
    var workoutLabel: String = "UPPER A"
    var exerciseName: String = "Ready to train"
    var setNumber: Int = 0
    var totalSets: Int = 0
    var targetSummary: String = "Start a workout on iPhone"
    var restEndsAt: Date?
    var isActive: Bool = false
    var isConnected: Bool = false

    override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
            if let initial = WatchPayload(dictionary: session.receivedApplicationContext) {
                apply(initial)
            }
        }
    }

    /// Sends a `completeSet` command to iPhone and starts an optimistic local rest countdown.
    func completeCurrentSet() {
        guard isActive else { return }
        if setNumber < totalSets { setNumber += 1 }
        restEndsAt = Date().addingTimeInterval(90)

        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        let payload: [String: Any] = ["command": "completeSet", "timestamp": Date().timeIntervalSince1970]
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        } else {
            session.transferUserInfo(payload)
        }
    }

    /// Skip the current exercise or end the workout on iPhone from the watch (Cesar, 16 Dec).
    func send(command: String) {
        guard isActive, WCSession.isSupported() else { return }
        let payload: [String: Any] = ["command": command, "timestamp": Date().timeIntervalSince1970]
        if WCSession.default.isReachable {
            WCSession.default.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        } else {
            WCSession.default.transferUserInfo(payload)
        }
    }

    private func apply(_ payload: WatchPayload) {
        // iPhone ended the session → end the watch workout too (saves it to Health / Fitness).
        if isActive && !payload.isActive { Task { await WatchWorkoutSession.shared.end() } }
        workoutLabel = payload.workoutLabel
        exerciseName = payload.exerciseName
        setNumber = payload.setNumber
        totalSets = payload.totalSets
        targetSummary = payload.targetSummary
        isActive = payload.isActive
        if let epoch = payload.restEndsEpoch, epoch > Date().timeIntervalSince1970 {
            restEndsAt = Date(timeIntervalSince1970: epoch)
        } else {
            restEndsAt = nil
        }
    }
}

extension WatchWorkoutStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?) {
        let initial = WatchPayload(dictionary: session.receivedApplicationContext)
        let active = (activationState == .activated)
        Task { @MainActor in
            self.isConnected = active
            if let initial { self.apply(initial) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let parsed = WatchPayload(dictionary: applicationContext) else { return }
        Task { @MainActor in self.apply(parsed) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let parsed = WatchPayload(dictionary: message) else { return }
        Task { @MainActor in self.apply(parsed) }
    }
}
