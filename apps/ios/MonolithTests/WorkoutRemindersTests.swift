import Foundation
import Testing
import UserNotifications
@testable import Monolith

@Suite("R1 Local Notifications (Workout Days & Rest Timer End)")
struct WorkoutRemindersTests {
    @Test func weekdaysMapTrainingFrequenciesDeterministically() {
        #expect(WorkoutReminders.weekdays(forDaysPerWeek: 2) == [2, 5])
        #expect(WorkoutReminders.weekdays(forDaysPerWeek: 3) == [2, 4, 6])
        #expect(WorkoutReminders.weekdays(forDaysPerWeek: 4) == [2, 3, 5, 6])
        #expect(WorkoutReminders.weekdays(forDaysPerWeek: 5) == [2, 3, 4, 5, 6])
        #expect(WorkoutReminders.weekdays(forDaysPerWeek: 6) == [2, 3, 4, 5, 6, 7])
    }

    @Test func buildsWeeklyCalendarRequestsForWorkoutDays() {
        let reqs = WorkoutReminders.workoutDayRequests(daysPerWeek: 4, hour: 7, minute: 30)
        #expect(reqs.count == 4)
        #expect(reqs[0].identifier == "monolith.workout.day.2")
        let trigger = reqs[0].trigger as? UNCalendarNotificationTrigger
        #expect(trigger?.repeats == true)
        #expect(trigger?.dateComponents.weekday == 2)
        #expect(trigger?.dateComponents.hour == 7)
        #expect(trigger?.dateComponents.minute == 30)
    }

    @Test func buildsRestTimerEndRequestAndRejectsNonPositiveInterval() {
        let req = WorkoutReminders.restTimerEndRequest(afterSeconds: 90, exerciseName: "Barbell Bench Press")
        #expect(req != nil)
        #expect(req?.identifier == WorkoutReminders.restEndIdentifier)
        #expect(req?.content.body.contains("Barbell Bench Press") == true)
        let trigger = req?.trigger as? UNTimeIntervalNotificationTrigger
        #expect(trigger?.timeInterval == 90)
        #expect(trigger?.repeats == false)

        #expect(WorkoutReminders.restTimerEndRequest(afterSeconds: 0, exerciseName: "Squat") == nil)
        #expect(WorkoutReminders.restTimerEndRequest(afterSeconds: -5, exerciseName: "Squat") == nil)
    }

    @MainActor
    @Test func reminderPreferencesRoundTripThroughUserDefaults() {
        let suite = UserDefaults(suiteName: "monolith.test.r1.\(UUID().uuidString)")!
        let store = WorkoutReminders(defaults: suite)
        var prefs = store.loadPreferences()
        #expect(!prefs.workoutRemindersEnabled)
        #expect(prefs.restTimerAlertsEnabled)

        prefs.workoutRemindersEnabled = true
        prefs.restTimerAlertsEnabled = false
        prefs.reminderHour = 18
        store.savePreferences(prefs)

        let reloaded = store.loadPreferences()
        #expect(reloaded == prefs)
    }
}
