import DesignSystem
import SwiftUI

extension ProgramRationale {
    /// The summary of the current week of the active program, as the preview and the overview show it.
    static func summary(planned: [PlannedExercise], profile: Profile, program: TrainingProgram?) -> Summary {
        summary(
            rows: planned.filter { $0.weekNumber == profile.week }.compactMap { p in
                p.exercise.map {
                    .init(sessionIndex: p.sessionIndex, order: p.order, exerciseId: p.exerciseId,
                          name: $0.name, pattern: $0.pattern, block: p.block,
                          sets: p.sets, repMin: p.repMin, repMax: p.repMax)
                }
            },
            labels: { ProgramSchedule.label($0) }, goal: profile.goal, experience: profile.experience,
            daysPerWeek: profile.daysPerWeek, sessionLengthMin: profile.sessionLengthMin,
            storedKind: program?.splitType, storedWhy: program?.whyItFits ?? [],
            storedPeriodization: program?.periodizationRaw)
    }
}

/// Split headline, "why" and weekly hard sets: shared by the onboarding preview and the program overview.
struct ProgramSummaryCards: View {
    let summary: ProgramRationale.Summary
    let goal: Goal

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                HStack(spacing: MonoSpacing.s8) {
                    MonoLabel(text: goal.label, color: MonoColor.primary)
                    if let period = summary.periodizationLabel {
                        MonoLabel(text: period.uppercased(), color: MonoColor.secondary)
                    }
                }
                Text(summary.kind.label).font(MonoFont.display(MonoTypeSize.headline1)).foregroundStyle(MonoColor.textPrimary)
                Text(summary.split).font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            ProgramCard(title: summary.personal ? "Why this fits you" : "Why this program") {
                ForEach(summary.reasons, id: \.self) { r in
                    Text("• " + r).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !summary.weeklyMuscleSets.isEmpty {
                muscleVolumeCard
            } else {
                ProgramCard(title: "Hard sets per week") {
                    ForEach(summary.weeklySets, id: \.0) { name, sets in
                        HStack { Text(name); Spacer(); Text("\(sets)").foregroundStyle(MonoColor.primary) }
                            .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                    }
                }
            }
        }
    }

    private var muscleVolumeCard: some View {
        let range = ProgramRationale.targetVolumeRange(for: goal)
        return ProgramCard(title: "Weekly sets per muscle", tag: "\(Int(range.lowerBound))–\(Int(range.upperBound)) TARGET") {
            ForEach(summary.weeklyMuscleSets, id: \.muscle) { item in
                HStack(spacing: MonoSpacing.s8) {
                    Text(item.muscle)
                    Spacer()
                    if item.status != .optimal {
                        Text(item.status == .low ? "LOW" : "HIGH")
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.statusLow)
                    }
                    Text(item.formattedSets)
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .foregroundStyle(item.status == .optimal ? MonoColor.primary : MonoColor.statusLow)
                }
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.textPrimary)
            }
            Text("Primary muscles count 1.0 set; secondary muscles count 0.5 set.")
                .font(MonoFont.body(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
                .padding(.top, MonoSpacing.s4)
        }
    }
}

/// A titled card on the program screens.
struct ProgramCard<Content: View>: View {
    let title: String
    var tag: String? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                Text(title).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                Spacer()
                if let tag { MonoLabel(text: tag, color: MonoColor.primary) }
            }
            content()
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
