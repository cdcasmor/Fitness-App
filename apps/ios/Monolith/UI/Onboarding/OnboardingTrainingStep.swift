import DesignSystem
import SwiftUI

/// Step 3 (U2): Daily activity (job + steps), experience, training days, session length, equipment & limitations.
struct AthleteStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void

    private let stepPresets = [4000, 7500, 10000, 12500]
    private let sessionPresets = [30, 45, 60, 75, 90]

    var body: some View {
        StepShell(index: 3, title: "Activity & training", next: "Review targets →", enabled: !draft.equipment.isEmpty, action: next) {
            OnboardingAccentHeader(title: "JOB / DAILY ACTIVITY")
            VStack(spacing: MonoSpacing.s8) {
                ForEach(JobActivity.allCases, id: \.self) { job in
                    let active = draft.activityJob == job
                    Button { draft.activityJob = job } label: {
                        HStack {
                            Text(job.label).font(MonoFont.body(MonoTypeSize.label1))
                                .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                            Spacer()
                            if active { Image(systemName: "checkmark").foregroundStyle(MonoColor.primary) }
                        }
                        .padding(MonoSpacing.s12)
                        .background(active ? MonoColor.surfaceContainer : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "TYPICAL DAILY STEPS")
            HStack(spacing: MonoSpacing.s8) {
                ForEach(stepPresets, id: \.self) { steps in
                    let active = draft.dailySteps == steps
                    Button { draft.dailySteps = steps } label: {
                        Text("\(steps / 1000)\(steps % 1000 == 500 ? ".5" : "")K")
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                            .background(active ? MonoColor.primary : MonoColor.surfaceLow, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "TRAINING EXPERIENCE")
            VStack(spacing: MonoSpacing.s8) {
                ForEach(Experience.allCases, id: \.self) { exp in
                    let active = draft.experience == exp
                    Button { draft.experience = exp } label: {
                        HStack {
                            Text(exp.label).font(MonoFont.mono(MonoTypeSize.label2))
                                .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                            Spacer()
                            if active { Image(systemName: "checkmark").foregroundStyle(MonoColor.primary) }
                        }
                        .padding(MonoSpacing.s12)
                        .background(active ? MonoColor.surfaceContainer : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "TRAINING DAYS / WEEK")
            HStack(spacing: MonoSpacing.s8) {
                ForEach(2...6, id: \.self) { d in
                    let active = draft.days == d
                    Button { draft.days = d } label: {
                        Text("\(d)D").font(MonoFont.mono(MonoTypeSize.label2))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                            .background(active ? MonoColor.primary : MonoColor.surfaceLow, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "SESSION LENGTH (MIN)")
            HStack(spacing: MonoSpacing.s8) {
                ForEach(sessionPresets, id: \.self) { mins in
                    let active = draft.sessionLengthMin == mins
                    Button { draft.sessionLengthMin = mins } label: {
                        Text("\(mins)M").font(MonoFont.mono(MonoTypeSize.label2))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                            .background(active ? MonoColor.primary : MonoColor.surfaceLow, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "EQUIPMENT")
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: MonoSpacing.s8) {
                ForEach(Equipment.allCases, id: \.self) { eq in
                    let active = draft.equipment.contains(eq)
                    Button {
                        if active { draft.equipment.remove(eq) } else { draft.equipment.insert(eq) }
                    } label: {
                        HStack {
                            Text(eq.label).font(MonoFont.mono(MonoTypeSize.label3))
                                .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                            Spacer()
                            Image(systemName: active ? "checkmark.square.fill" : "square")
                                .foregroundStyle(active ? MonoColor.primary : MonoColor.secondary)
                        }
                        .padding(MonoSpacing.s12)
                        .background(active ? MonoColor.surfaceContainer : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            OnboardingAccentHeader(title: "INJURIES OR LIMITATIONS (OPTIONAL)")
            TextField("", text: $draft.limitations,
                      prompt: Text("Any movements to avoid?").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary),
                      axis: .vertical)
                .lineLimit(2...4).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                .padding(MonoSpacing.s12).background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
    }
}
