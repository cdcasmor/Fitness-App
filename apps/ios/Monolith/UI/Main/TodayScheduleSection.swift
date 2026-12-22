import DesignSystem
import SwiftUI

/// Today's workout on the real-day schedule (D-77): the workout on a training day, a rest card otherwise,
/// and the choices when the week no longer fits. Falls back to the plain workout until a schedule exists.
struct TodayScheduleSection<Hero: View>: View {
    @Bindable var profile: Profile
    @ViewBuilder let hero: () -> Hero

    private var calendar: Calendar { NutritionDays.calendar(profile.timeZone) }

    var body: some View {
        if let week = ScheduleStore.shared.week(for: profile) {
            let now = Date.now
            if week.shortBy(now: now, calendar: calendar) > 0 {
                ScheduleChoiceCard(profile: profile, week: week, now: now)
            }
            switch week.day(now: now, calendar: calendar) {
            case .train:
                hero()
                Button { ScheduleStore.shared.update(profile) { w, _ in w.rest(now: .now) } } label: {
                    Label("Rest today", systemImage: "moon.zzz")
                        .font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(MonoColor.surfaceContainer, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Moves today's workout to your next free day")
            case let day:
                RestDayCard(profile: profile, week: week, day: day,
                            next: week.nextTrainingDay(now: now, calendar: calendar), calendar: calendar)
            }
        } else {
            hero()
        }
    }
}

/// A day without a planned workout: what comes next, and a way to train anyway.
struct RestDayCard: View {
    @Bindable var profile: Profile
    let week: TrainingWeek
    let day: TrainingWeek.Day
    let next: Date
    let calendar: Calendar

    private var nextIndex: Int { ExerciseEncyclopedia.todaySessionIndex(for: profile) }

    private var title: String {
        switch day {
        case .doneToday: "Done for today"
        case .weekComplete: "Week \(week.week) complete"
        case .restedToday: "Resting today"
        case .plannedRest, .train: "Rest day"
        }
    }

    private var nextText: String {
        let name = ProgramSchedule.label(nextIndex)
        let when = calendar.isDateInTomorrow(next) ? "tomorrow" : next.formatted(.dateTime.weekday(.wide))
        return week.isComplete ? "Week \(week.weekForNextSession) starts \(when) with \(name)." : "Next: \(name), \(when)."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Week \(week.week) · \(week.countText)", color: MonoColor.primary)
                Spacer()
                Image(systemName: day == .doneToday || day == .weekComplete ? "checkmark" : "moon.zzz")
                    .foregroundStyle(MonoColor.primary).accessibilityHidden(true)
            }
            MonoHeading(text: title, size: MonoTypeSize.headline1)
            Text(nextText).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            HStack(spacing: MonoSpacing.s8) {
                if day == .restedToday {
                    Button { ScheduleStore.shared.update(profile) { w, _ in w.undoRest() } } label: { pill("Undo rest") }
                        .buttonStyle(.plain)
                }
                NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: nextIndex) } label: {
                    pill(day == .doneToday ? "See next workout" : "Train anyway")
                }
                .buttonStyle(.plain)
            }
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func pill(_ text: String) -> some View {
        Text(text).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(MonoColor.surfaceHigh, in: Capsule())
            .contentShape(Capsule())
    }
}
