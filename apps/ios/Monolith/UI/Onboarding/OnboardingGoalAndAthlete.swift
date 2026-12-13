import DesignSystem
import SwiftUI

/// Step 3 (`goal_selection_refined`): expandable protocol selection rows with 2 px lime left accent.
struct GoalStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void

    var body: some View {
        StepShell(index: 3, title: "", next: "Confirm selection →", enabled: true, action: next) {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "[ PROTOCOL SELECTION ]", color: MonoColor.primary)
                HStack(spacing: 0) {
                    Text("DEFINE YOUR\nOBJECTIVE")
                        .font(MonoFont.display(MonoTypeSize.display1))
                        .foregroundStyle(MonoColor.textPrimary)
                    Text(".")
                        .font(MonoFont.display(MonoTypeSize.display1))
                        .foregroundStyle(MonoColor.primary)
                }
            }

            VStack(spacing: MonoSpacing.s8) {
                ForEach(Goal.allCases, id: \.self) { goal in
                    let selected = draft.goal == goal
                    Button { draft.goal = goal } label: {
                        goalRow(goal: goal, selected: selected)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func goalRow(goal: Goal, selected: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                Text(goal.label)
                    .font(MonoFont.display(MonoTypeSize.headline2))
                    .foregroundStyle(selected ? MonoColor.textPrimary : MonoColor.secondary)
                Spacer()
                Image(systemName: selected ? "arrow.down" : "chevron.right")
                    .font(.system(size: MonoTypeSize.label1, weight: .bold))
                    .foregroundStyle(selected ? MonoColor.primary : MonoColor.secondary)
            }
            if selected {
                Text(goal.blurb)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                    .multilineTextAlignment(.leading)
                HStack {
                    Text("SELECT PROTOCOL")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(1)
                        .foregroundStyle(MonoColor.primary)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: MonoTypeSize.label2, weight: .bold))
                        .foregroundStyle(MonoColor.primary)
                }
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceLow)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
            }
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(selected ? MonoColor.surfaceContainer : MonoColor.bgBase)
        .overlay(alignment: .leading) {
            if selected { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}

/// Step 4 (`athlete_setup_final`): training experience, weekly commitment, mileage presets, and injuries.
struct AthleteStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void
    private let mileagePresets: [(label: String, km: String)] = [
        ("0–5 KM / WK", "5"),
        ("10–20 KM / WK", "15"),
        ("30+ KM / WK", "30"),
    ]

    var body: some View {
        StepShell(index: 4, title: "Your starting point", next: "Continue →", enabled: true, action: next) {
            Text("Let's dial in the details to build your 6-week block.")
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)

            OnboardingAccentHeader(title: "TRAINING EXPERIENCE")
            VStack(spacing: MonoSpacing.s8) {
                ForEach(Experience.allCases, id: \.self) { exp in
                    let active = draft.experience == exp
                    Button { draft.experience = exp } label: {
                        HStack {
                            Text(exp.label)
                                .font(MonoFont.mono(MonoTypeSize.label1))
                                .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                            Spacer()
                            if active {
                                Image(systemName: "checkmark")
                                    .font(.system(size: MonoTypeSize.label1, weight: .bold))
                                    .foregroundStyle(MonoColor.primary)
                            }
                        }
                        .padding(MonoSpacing.s12)
                        .background(active ? MonoColor.surfaceHigh : MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "WEEKLY COMMITMENT")
            HStack(spacing: MonoSpacing.s8) {
                ForEach(3...6, id: \.self) { d in
                    let active = draft.days == d
                    Button { draft.days = d } label: {
                        Text("\(d) DAYS")
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                            .background(active ? MonoColor.primary : MonoColor.surfaceLow)
                            .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "WEEKLY MILEAGE (OPTIONAL)")
            VStack(spacing: MonoSpacing.s8) {
                ForEach(mileagePresets, id: \.km) { preset in
                    let active = draft.mileageKm == preset.km
                    Button { draft.mileageKm = active ? "" : preset.km } label: {
                        HStack {
                            Text(preset.label)
                                .font(MonoFont.mono(MonoTypeSize.label1))
                                .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                            Spacer()
                            if active {
                                Image(systemName: "checkmark")
                                    .font(.system(size: MonoTypeSize.label1, weight: .bold))
                                    .foregroundStyle(MonoColor.primary)
                            }
                        }
                        .padding(MonoSpacing.s12)
                        .background(active ? MonoColor.surfaceHigh : MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "INJURIES & LIMITATIONS")
            TextField(
                "",
                text: $draft.limitations,
                prompt: Text("Any nagging injuries or movements that cause pain?")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary),
                axis: .vertical
            )
            .lineLimit(3...5)
            .font(MonoFont.body(MonoTypeSize.label1))
            .foregroundStyle(MonoColor.textPrimary)
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceLow)
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        }
    }
}
