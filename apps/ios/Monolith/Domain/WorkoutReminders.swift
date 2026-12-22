import Foundation
import UserNotifications

/// Persisted reminder preferences (R1).
struct ReminderPreferences: Codable, Equatable, Sendable {
    var workoutRemindersEnabled: Bool = false
    var restTimerAlertsEnabled: Bool = true
    var reminderHour: Int = 8
    var reminderMinute: Int = 0
}

/// R1: Local notification scheduler for training days and rest-timer completion.
@MainActor
final class WorkoutReminders {
    static let shared = WorkoutReminders()

    nonisolated static let workoutIdentifierPrefix = "monolith.workout.day."
    nonisolated static let restEndIdentifier = "monolith.rest.end"
    private static let prefsKey = "monolith.reminders.prefs.v1" // gitleaks:allow (UserDefaults key name, not a secret)

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadPreferences() -> ReminderPreferences {
        guard let data = defaults.data(forKey: Self.prefsKey),
              let decoded = try? JSONDecoder().decode(ReminderPreferences.self, from: data) else {
            return ReminderPreferences()
        }
        return decoded
    }

    func savePreferences(_ prefs: ReminderPreferences) {
        if let data = try? JSONEncoder().encode(prefs) {
            defaults.set(data, forKey: Self.prefsKey)
        }
    }

    /// Maps training frequency (2–6 days/week) to Gregorian Calendar weekday integers (1 = Sun ... 7 = Sat).
    nonisolated static func weekdays(forDaysPerWeek days: Int) -> [Int] {
        switch max(2, min(6, days)) {
        case 2: [2, 5]             // Mon, Thu
        case 3: [2, 4, 6]          // Mon, Wed, Fri
        case 4: [2, 3, 5, 6]       // Mon, Tue, Thu, Fri
        case 5: [2, 3, 4, 5, 6]    // Mon–Fri
        default: [2, 3, 4, 5, 6, 7] // Mon–Sat
        }
    }

    /// Builds weekly `UNNotificationRequest` items for scheduled training days.
    /// `trainingDays` (Monday = 0) are the lifter's own days; without them the default pattern is used.
    nonisolated static func workoutDayRequests(daysPerWeek: Int, trainingDays: [Int]? = nil, hour: Int, minute: Int) -> [UNNotificationRequest] {
        let days = trainingDays.map { $0.map { ($0 + 1) % 7 + 1 }.sorted() } ?? weekdays(forDaysPerWeek: daysPerWeek)
        return days.map { weekday in
            let content = UNMutableNotificationContent()
            content.title = "Training day"
            content.body = "Your Monolith session is ready when you are."
            content.sound = .default

            var components = DateComponents()
            components.weekday = weekday
            components.hour = max(0, min(23, hour))
            components.minute = max(0, min(59, minute))

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            return UNNotificationRequest(
                identifier: "\(workoutIdentifierPrefix)\(weekday)",
                content: content,
                trigger: trigger
            )
        }
    }

    /// Builds a one-shot `UNNotificationRequest` firing when the active rest timer ends.
    nonisolated static func restTimerEndRequest(afterSeconds seconds: TimeInterval, exerciseName: String) -> UNNotificationRequest? {
        guard seconds > 1 else { return nil }
        let content = UNMutableNotificationContent()
        content.title = "Rest complete"
        content.body = exerciseName.isEmpty ? "Time for your next set." : "Up next: \(exerciseName)"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        return UNNotificationRequest(identifier: restEndIdentifier, content: content, trigger: trigger)
    }

    /// Requests notification authorization if needed and syncs weekly workout-day reminders.
    @discardableResult
    func syncWorkoutReminders(prefs: ReminderPreferences, daysPerWeek: Int, trainingDays: [Int]? = nil) async -> Bool {
        savePreferences(prefs)
        let center = UNUserNotificationCenter.current()
        let oldIds = (1...7).map { "\(Self.workoutIdentifierPrefix)\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: oldIds)

        guard prefs.workoutRemindersEnabled else { return true }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return false }

        for req in Self.workoutDayRequests(daysPerWeek: daysPerWeek, trainingDays: trainingDays,
                                                hour: prefs.reminderHour, minute: prefs.reminderMinute) {
            try? await center.add(req)
        }
        return true
    }

    /// Schedules a local notification when the rest timer expires (if rest alerts are enabled).
    func scheduleRestEnd(at restEnds: Date, exerciseName: String) {
        let prefs = loadPreferences()
        guard prefs.restTimerAlertsEnabled else { return }
        let seconds = restEnds.timeIntervalSinceNow
        guard let req = Self.restTimerEndRequest(afterSeconds: seconds, exerciseName: exerciseName) else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.restEndIdentifier])
        Task {
            let settings = await center.notificationSettings()
            if settings.authorizationStatus == .notDetermined {
                _ = try? await center.requestAuthorization(options: [.alert, .sound])
            }
            try? await center.add(req)
        }
    }

    /// Cancels any pending rest-end notification (on skip, rest finish, discard, or workout end).
    func cancelRestEnd() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.restEndIdentifier])
    }
}
