import AppIntents
import Foundation

/// Commands sent from the Live Activity / Dynamic Island buttons (and the watch) to the running
/// workout on iPhone (owner, 16 Dec). LiveActivityIntent runs in the app's process, so the app
/// observes `WorkoutCommand.notification` and acts on its live session.
public enum WorkoutCommand: String, Sendable, CaseIterable {
    case completeSet, skipExercise, endWorkout
    public static let notification = Notification.Name("monolith.workoutCommand")

    /// True while a workout screen is open to receive commands (set by the app).
    @MainActor public static var liveSessionActive = false
    /// Called when a command arrives with no workout open, e.g. the app was closed and the workout discarded.
    /// The app ends the leftover Live Activity there instead of the button silently doing nothing.
    @MainActor public static var onUnhandled: (() -> Void)?
}

@available(iOS 17.0, watchOS 10.0, *)
public struct WorkoutCommandIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Workout command"
    public static let isDiscoverable = false

    @Parameter(title: "Command") public var command: String

    public init() {}
    public init(_ command: WorkoutCommand) { self.command = command.rawValue }

    @MainActor
    public func perform() async throws -> some IntentResult {
        if WorkoutCommand.liveSessionActive {
            NotificationCenter.default.post(name: WorkoutCommand.notification, object: command)
        } else {
            WorkoutCommand.onUnhandled?()
        }
        return .result()
    }
}

/// Lets the app and widget extension discover intents defined in this package.
public struct DesignSystemIntents: AppIntentsPackage {}
