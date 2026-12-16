import AppIntents
import Foundation

/// Commands sent from the Live Activity / Dynamic Island buttons (and the watch) to the running
/// workout on iPhone (Cesar, 16 Dec). LiveActivityIntent runs in the app's process, so the app
/// observes `WorkoutCommand.notification` and acts on its live session.
public enum WorkoutCommand: String, Sendable, CaseIterable {
    case completeSet, skipExercise, endWorkout
    public static let notification = Notification.Name("monolith.workoutCommand")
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
        NotificationCenter.default.post(name: WorkoutCommand.notification, object: command)
        return .result()
    }
}

/// Lets the app and widget extension discover intents defined in this package.
public struct DesignSystemIntents: AppIntentsPackage {}
