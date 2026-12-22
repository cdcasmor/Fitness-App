import DesignSystem
import SwiftUI

/// Shown when the week's workouts no longer fit in its days (D-77): push, drop the last, or skip one.
/// After a week or more away: repeat the week, or repeat it with two lighter sessions first.
struct ScheduleChoiceCard: View {
    @Bindable var profile: Profile
    let week: TrainingWeek
    let now: Date

    private var calendar: Calendar { NutritionDays.calendar(profile.timeZone) }
    private var remaining: [Int] { week.remaining(from: profile.completedSessions) }
    private var short: Int { week.shortBy(now: now, calendar: calendar) }
    private var comeback: Bool { week.isComeback(now: now, calendar: calendar) }

    private var advice: ScheduleAdvice.Advice {
        ScheduleAdvice.advise(done: week.done.map(ProgramSchedule.label), remaining: remaining.map(ProgramSchedule.label), shortBy: short)
    }

    private var pushedEnd: String {
        var pushed = week
        pushed.push(now: now, calendar: calendar)
        return TrainingWeek.add(-1, to: pushed.end, calendar).formatted(.dateTime.weekday(.wide))
    }

    private var dropWarning: String? {
        ScheduleAdvice.warning(order: remaining.dropLast(short).map(ProgramSchedule.label))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: "Week \(week.week) · \(week.countText)", color: MonoColor.primary)
            MonoHeading(text: comeback ? "Welcome back" : "Your week needs a change", size: MonoTypeSize.headline2)
            Text(comeback
                 ? "It's been a week or more since your last workout, so week \(week.week) starts again from today."
                 : "\(count(week.left, "workout")) left, \(count(week.daysLeft(now: now, calendar: calendar), "day")) to do \(week.left == 1 ? "it" : "them").")
                .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            if comeback {
                Button { ScheduleStore.shared.repeatWeek(easy: true, profile: profile) } label: {
                    row("Ease back in", "Your first two workouts are 15% lighter, then back to plan.", recommended: true)
                }
                Button { ScheduleStore.shared.repeatWeek(easy: false, profile: profile) } label: {
                    row("Repeat the week", "Same weights as before.", recommended: false)
                }
            } else {
                Button { ScheduleStore.shared.update(profile) { w, cal in w.push(now: .now, calendar: cal) } } label: {
                    row("Push workouts", "Keep all \(week.left). Your week ends \(pushedEnd).", recommended: advice.recommended == .push)
                }
                Button { ScheduleStore.shared.dropLast(profile: profile) } label: {
                    row(short == 1 ? "Drop the last one" : "Drop the last \(short)",
                        "Miss \(remaining.suffix(short).map(ProgramSchedule.label).joined(separator: ", ")). Next week starts on time.\(dropWarning.map { " \($0)" } ?? "")",
                        recommended: advice.recommended == .dropLast)
                }
                Menu {
                    ForEach(Array(remaining.enumerated()), id: \.element) { position, counter in
                        Button(skipTitle(position: position, counter: counter)) { ScheduleStore.shared.skip(counter, profile: profile) }
                    }
                } label: {
                    row("Skip one", "Choose which workout to miss.", recommended: false)
                }
                Text(advice.reason).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
        }
        .buttonStyle(.plain)
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous).stroke(MonoColor.primary, lineWidth: 1))
    }

    /// Two leg days back to back is worth knowing before choosing which one goes.
    private func skipTitle(position: Int, counter: Int) -> String {
        var order = remaining
        order.remove(at: position)
        let warns = ScheduleAdvice.warning(order: order.map(ProgramSchedule.label)) != nil
        return (position == 0 ? "\(ProgramSchedule.label(counter)) (next)" : ProgramSchedule.label(counter))
            + (warns ? " · leg days back to back" : "")
    }

    private func count(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }

    private func row(_ title: String, _ detail: String, recommended: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            HStack {
                Text(title).font(MonoFont.mono(MonoTypeSize.body))
                Spacer()
                if recommended { MonoLabel(text: "Recommended", color: MonoColor.primary) }
            }
            Text(detail).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(MonoColor.textPrimary)
        .padding(MonoSpacing.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceHigh, in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
        .contentShape(Rectangle())
    }
}
