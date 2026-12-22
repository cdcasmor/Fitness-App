import DesignSystem
import Foundation
import Observation
import WatchConnectivity

/// Shared workout snapshot synced between iPhone and Apple Watch via WatchConnectivity (W1).
struct WatchWorkoutState: Codable, Equatable, Sendable {
    var workoutLabel: String
    var exerciseName: String
    var setNumber: Int
    var totalSets: Int
    var targetSummary: String
    var restEndsEpoch: Double?
    var isActive: Bool

    static let idle = WatchWorkoutState(
        workoutLabel: "UPPER A",
        exerciseName: "Ready to train",
        setNumber: 0,
        totalSets: 0,
        targetSummary: "Start a session on iPhone",
        restEndsEpoch: nil,
        isActive: false
    )

    func dictionaryPayload() -> [String: Any] {
        var dict: [String: Any] = [
            "workoutLabel": workoutLabel,
            "exerciseName": exerciseName,
            "setNumber": setNumber,
            "totalSets": totalSets,
            "targetSummary": targetSummary,
            "isActive": isActive
        ]
        if let restEndsEpoch { dict["restEndsEpoch"] = restEndsEpoch }
        return dict
    }

    init(
        workoutLabel: String,
        exerciseName: String,
        setNumber: Int,
        totalSets: Int,
        targetSummary: String,
        restEndsEpoch: Double?,
        isActive: Bool
    ) {
        self.workoutLabel = workoutLabel
        self.exerciseName = exerciseName
        self.setNumber = setNumber
        self.totalSets = totalSets
        self.targetSummary = targetSummary
        self.restEndsEpoch = restEndsEpoch
        self.isActive = isActive
    }

    init?(dictionary: [String: Any]) {
        guard let workoutLabel = dictionary["workoutLabel"] as? String,
              let exerciseName = dictionary["exerciseName"] as? String,
              let setNumber = dictionary["setNumber"] as? Int,
              let totalSets = dictionary["totalSets"] as? Int,
              let targetSummary = dictionary["targetSummary"] as? String,
              let isActive = dictionary["isActive"] as? Bool else {
            return nil
        }
        self.workoutLabel = workoutLabel
        self.exerciseName = exerciseName
        self.setNumber = setNumber
        self.totalSets = totalSets
        self.targetSummary = targetSummary
        self.restEndsEpoch = dictionary["restEndsEpoch"] as? Double
        self.isActive = isActive
    }
}

/// iPhone-side WatchConnectivity bridge sending live workout updates and handling `completeSet` from Watch.
@MainActor @Observable
final class WatchSessionBridge: NSObject {
    static let shared = WatchSessionBridge()
    nonisolated static let completeSetCommand = "completeSet"

    @ObservationIgnored var onCompleteSetFromWatch: (() -> Void)?
    @ObservationIgnored private var activated = false
    /// Live heart rate relayed from the watch workout (nil when no watch workout is running).
    private(set) var heartRate: HeartRateReading?
    /// The watch said it is recording this workout (or is sending heart rate, which means the same).
    private(set) var watchRecording = false
    /// Why the watch couldn't record, in its own words.
    private(set) var watchError: String?
    /// Called for each new reading; WatchConnectivity wakes the app for it, so the Lock Screen can follow.
    @ObservationIgnored var onHeartRate: (() -> Void)?

    /// Before asking the watch to start: forget what it said about the last workout.
    func resetWatchStatus() {
        watchRecording = false
        watchError = nil
        heartRate = nil
    }

    func activateIfNeeded() {
        guard !activated, WCSession.isSupported() else { return }
        activated = true
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func push(state: WatchWorkoutState) {
        if !state.isActive { heartRate = nil }
        activateIfNeeded()
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        let payload = state.dictionaryPayload()
        try? session.updateApplicationContext(payload)
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
    }

    static func makeState(
        from model: ActiveSessionModel,
        expandedExerciseId: UUID?,
        restEnds: Date?
    ) -> WatchWorkoutState {
        let active = model.exercises.first(where: { $0.id == expandedExerciseId && !$0.skipped })
            ?? model.exercises.first(where: { !$0.skipped && !$0.sets.allSatisfy(\.done) })
            ?? model.exercises.first(where: { !$0.skipped })

        guard let active else {
            return WatchWorkoutState(
                workoutLabel: model.label,
                exerciseName: "Workout complete",
                setNumber: model.completedSets,
                totalSets: model.totalSets,
                targetSummary: "End workout on iPhone",
                restEndsEpoch: restEnds?.timeIntervalSince1970,
                isActive: true
            )
        }

        let name = ExerciseCatalog.exercise(active.exerciseId)?.name ?? active.exerciseId
        let nextIndex = active.sets.firstIndex(where: { !$0.done }) ?? max(0, active.sets.count - 1)
        let set = active.sets.indices.contains(nextIndex) ? active.sets[nextIndex] : nil
        let unitShort = WeightDisplay.shortLabel(model.units)
        let loadPart = (set?.load.isEmpty == false) ? "\(set!.load) \(unitShort) × " : ""
        let target = "\(loadPart)\(set?.reps ?? "\(active.planned.repsTarget)") reps"

        return WatchWorkoutState(
            workoutLabel: model.label,
            exerciseName: name,
            setNumber: min(active.sets.count, active.sets.filter(\.done).count + 1),
            totalSets: active.sets.count,
            targetSummary: target,
            restEndsEpoch: restEnds?.timeIntervalSince1970,
            isActive: true
        )
    }

    /// Completes the next unfinished set on the active exercise; returns its block for rest timer scheduling.
    @discardableResult
    /// `previousSessionE1rm` gives the last session's best e1RM (kg) per exercise, so the RPE check matches a tap.
    static func completeNextSet(in model: ActiveSessionModel, expandedExerciseId: UUID?,
                                previousSessionE1rm: (String) -> Double? = { _ in nil }) -> Int? {
        let exIndex = model.exercises.firstIndex(where: { $0.id == expandedExerciseId && !$0.skipped && !$0.sets.allSatisfy(\.done) })
            ?? model.exercises.firstIndex(where: { !$0.skipped && !$0.sets.allSatisfy(\.done) })
        guard let exIndex,
              let setIndex = model.exercises[exIndex].sets.firstIndex(where: { !$0.done }) else {
            return nil
        }
        model.exercises[exIndex].sets[setIndex].done = true
        let prev = previousSessionE1rm(model.exercises[exIndex].exerciseId)
        model.exercises[exIndex].autofill(after: setIndex, completed: true, previousSessionE1rm: prev, units: model.units)
        return model.exercises[exIndex].planned.block
    }
}

extension WatchSessionBridge: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?) {}
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        if let bpm = message["heartRate"] as? Double {
            let at = (message["at"] as? Double).map(Date.init(timeIntervalSince1970:)) ?? .now
            Task { @MainActor in
                self.heartRate = HeartRateReading(bpm: bpm, at: min(at, .now))
                self.watchRecording = true
                self.onHeartRate?()
            }
            return
        }
        if let status = message["workoutStatus"] as? String {
            let error = message["error"] as? String
            Task { @MainActor in
                self.watchRecording = status == "running"
                self.watchError = status == "failed" ? (error ?? "The watch couldn't start recording.") : nil
            }
            return
        }
        if let cmd = message["command"] as? String, cmd != Self.completeSetCommand, WorkoutCommand(rawValue: cmd) != nil {
            Task { @MainActor in NotificationCenter.default.post(name: WorkoutCommand.notification, object: cmd) }
            return
        }
        guard (message["command"] as? String) == Self.completeSetCommand else { return }
        Task { @MainActor in self.onCompleteSetFromWatch?() }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard (userInfo["command"] as? String) == Self.completeSetCommand else { return }
        Task { @MainActor in self.onCompleteSetFromWatch?() }
    }
}
