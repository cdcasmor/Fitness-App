import DesignSystem
import SwiftData
import SwiftUI
import UIKit

/// L5: Exercise detail screen with demo image area, PR history, coaching cues, and swap alternatives.
/// Keeps the native iOS glass back button via NavigationStack.
struct ExerciseDetailView: View {
    let exercise: Exercise
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]

    var body: some View {
        let cue = ExerciseCues.cue(exercise.id)
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "\(exercise.pattern.label) · \(exercise.equipment.label)", color: MonoColor.primary)
                    MonoHeading(text: exercise.name, size: MonoTypeSize.display2)
                }

                demoArea

                ExerciseHistoryCard(
                    exerciseName: exercise.name,
                    history: HistoryMetrics.exerciseHistory(
                        for: exercise.id,
                        from: logs.map(HistoryMetrics.SessionRecord.init(log:))
                    )
                )

                if let cue {
                    sectionCard(label: "Setup", bodyText: cue.setup, bodyColor: MonoColor.textPrimary)

                    VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                        MonoLabel(text: "Execution cues", color: MonoColor.secondary)
                        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                            ForEach(Array(cue.cues.enumerated()), id: \.offset) { idx, line in
                                HStack(alignment: .top, spacing: MonoSpacing.s8) {
                                    Text(String(format: "%02d", idx + 1))
                                        .font(MonoFont.mono(MonoTypeSize.label2))
                                        .foregroundStyle(MonoColor.primary)
                                    Text(line.uppercased())
                                        .font(MonoFont.mono(MonoTypeSize.label1))
                                        .foregroundStyle(MonoColor.textPrimary)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(MonoSpacing.s12)
                        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                    }

                    sectionCard(label: "Common mistake", bodyText: cue.mistake, bodyColor: MonoColor.secondary)
                }

                swapSection
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }

    @ViewBuilder
    private var demoArea: some View {
        if let assetName = MediaAssets.exerciseThumbnail(forExerciseId: exercise.id),
           UIImage(named: assetName) != nil {
            ZStack(alignment: .topLeading) {
                Image(assetName)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .clipped()
                MonoLabel(text: "Demo photo", color: MonoColor.primary)
                    .padding(.horizontal, MonoSpacing.s8)
                    .padding(.vertical, MonoSpacing.s4)
                    .background(MonoColor.bgBase.opacity(0.85))
                    .padding(MonoSpacing.s12)
            }
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        } else {
            VStack(spacing: MonoSpacing.s8) {
                Text(LibraryCatalog.equipmentBadge(for: exercise.equipment))
                    .font(MonoFont.display(MonoTypeSize.display1))
                    .foregroundStyle(MonoColor.primary)
                MonoLabel(text: "Demo coming soon", color: MonoColor.textPrimary)
                Text("Exercise demo imagery will be added in an upcoming update.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 180)
            .padding(MonoSpacing.s16)
            .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        }
    }

    private func sectionCard(label: String, bodyText: String, bodyColor: Color) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: label, color: MonoColor.secondary)
            Text(bodyText)
                .font(MonoFont.body())
                .foregroundStyle(bodyColor)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        }
    }

    private var swapSection: some View {
        let alts = SwapEstimator.alternatives(for: exercise, owned: Set(Equipment.allCases))
        return VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "Swap options", color: MonoColor.secondary)
            if alts.isEmpty {
                Text("No same-pattern swaps in catalog.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            } else {
                ForEach(alts) { alt in
                    HStack {
                        Text(alt.name.uppercased())
                            .font(MonoFont.mono(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.textPrimary)
                        Spacer()
                        MonoLabel(text: alt.equipment.label, color: MonoColor.secondary)
                    }
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
            }
        }
    }
}
