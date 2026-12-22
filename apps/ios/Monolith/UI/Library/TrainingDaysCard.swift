import DesignSystem
import SwiftUI

/// Pick which days you train (D-77); the rest are rest days. Reminders follow the same days.
struct TrainingDaysCard: View {
    @Bindable var profile: Profile
    @State private var selection: Set<Int> = []

    private let letters = ["M", "T", "W", "T", "F", "S", "S"]
    private let names = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    private var needed: Int { min(7, max(1, profile.daysPerWeek)) }

    var body: some View {
        if let week = ScheduleStore.shared.week(for: profile) {
            ProgramCard(title: "Training days") {
                HStack(spacing: MonoSpacing.s4) {
                    ForEach(0..<7, id: \.self) { day in
                        let on = selection.contains(day)
                        Button { toggle(day) } label: {
                            Text(letters[day]).font(MonoFont.mono(MonoTypeSize.label1))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(on ? MonoColor.onPrimary : MonoColor.secondary)
                                .background(on ? MonoColor.primary : MonoColor.surfaceHigh, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(names[day])
                        .accessibilityValue(on ? "Training day" : "Rest day")
                    }
                }
                Text(selection.count == needed
                     ? "Rest days are flexible: rest when you need to and the workout moves to your next free day."
                     : "Pick \(needed) days (\(selection.count) chosen).")
                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            .onAppear { selection = Set(week.trainingDays) }
        }
    }

    private func toggle(_ day: Int) {
        if selection.contains(day) { selection.remove(day) } else if selection.count < needed { selection.insert(day) } else { return }
        guard selection.count == needed else { return }
        ScheduleStore.shared.update(profile) { week, _ in week.setTrainingDays(selection) }
        let prefs = WorkoutReminders.shared.loadPreferences()
        if prefs.workoutRemindersEnabled {
            let days = selection.sorted()
            Task { await WorkoutReminders.shared.syncWorkoutReminders(prefs: prefs, daysPerWeek: profile.daysPerWeek, trainingDays: days) }
        }
    }
}
