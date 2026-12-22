import DesignSystem
import SwiftUI

/// R1: Native SwiftUI Switch toggles in Profile/Settings for workout-day reminders and rest-timer alerts.
struct RemindersSettingsSection: View {
    let daysPerWeek: Int
    var trainingDays: [Int]? = nil
    @State private var prefs: ReminderPreferences = WorkoutReminders.shared.loadPreferences()
    @State private var permissionDenied = false

    var body: some View {
        SettingsSectionBox(title: "REMINDERS") {
            SettingsToggleRow(
                title: "Workout day reminders",
                isOn: Binding(
                    get: { prefs.workoutRemindersEnabled },
                    set: { enabled in
                        prefs.workoutRemindersEnabled = enabled
                        Task {
                            let ok = await WorkoutReminders.shared.syncWorkoutReminders(
                                prefs: prefs,
                                daysPerWeek: daysPerWeek,
                                trainingDays: trainingDays
                            )
                            permissionDenied = enabled && !ok
                            if !ok { prefs.workoutRemindersEnabled = false }
                        }
                    }
                )
            )
            SettingsRowDivider()
            SettingsToggleRow(
                title: "Rest timer end alerts",
                isOn: Binding(
                    get: { prefs.restTimerAlertsEnabled },
                    set: { enabled in
                        prefs.restTimerAlertsEnabled = enabled
                        WorkoutReminders.shared.savePreferences(prefs)
                        if !enabled { WorkoutReminders.shared.cancelRestEnd() }
                    }
                )
            )
            if permissionDenied {
                SettingsRowDivider()
                Text("Enable notifications for Monolith in iOS Settings to receive reminders.")
                    .font(MonoFont.body(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
                    .padding(.horizontal, MonoSpacing.s16)
                    .padding(.vertical, MonoSpacing.s12)
            }
        }
    }
}
