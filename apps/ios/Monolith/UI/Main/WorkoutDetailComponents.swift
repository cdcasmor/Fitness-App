import DesignSystem
import SwiftUI
import UIKit

/// W1: Workout hero photo with tag chips and oversized bold-italic title.
struct WorkoutHeroHeader: View {
    let heroAssetName: String
    let label: String
    let goalTag: String
    let week: Int

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if UIImage(named: heroAssetName) != nil {
                Image(heroAssetName)
                    .resizable().scaledToFill()
                    .frame(maxWidth: .infinity, minHeight: 240, maxHeight: 270).clipped()
            } else {
                Rectangle().fill(MonoColor.surfaceContainer)
                    .frame(maxWidth: .infinity, minHeight: 240, maxHeight: 270)
            }
            LinearGradient(
                colors: [MonoColor.bgBase.opacity(0.15), MonoColor.bgBase.opacity(0.75), MonoColor.bgBase],
                startPoint: .top, endPoint: .bottom
            )
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack(spacing: MonoSpacing.s8) {
                    tagChip(goalTag, highlighted: true)
                    tagChip(String(format: "WEEK %02d", week), highlighted: false)
                    tagChip(week >= 6 ? "DELOAD" : "PHASE 01", highlighted: false)
                }
                MonoHeading(text: label, size: MonoTypeSize.display1)
            }
            .padding(MonoSpacing.s16)
        }
        .overlay(alignment: .leading) {
            Rectangle().fill(MonoColor.primary).frame(width: 2)
        }
    }

    private func tagChip(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .font(MonoFont.mono(MonoTypeSize.label3))
            .tracking(1)
            .padding(.horizontal, MonoSpacing.s8)
            .padding(.vertical, MonoSpacing.s4)
            .foregroundStyle(highlighted ? MonoColor.onPrimary : MonoColor.textPrimary)
            .background(highlighted ? MonoColor.primary : MonoColor.surfaceContainer)
            .overlay(Rectangle().stroke(highlighted ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
    }
}

/// W1: Three horizontal telemetry stat tiles (DURATION / DIFFICULTY / EST. KCAL).
struct WorkoutStatStrip: View {
    let summary: WorkoutEstimates.Summary

    var body: some View {
        HStack(spacing: MonoSpacing.s8) {
            tile(label: "DURATION", value: "\(summary.durationMinutes) MIN", accent: true)
            tile(label: "DIFFICULTY", value: summary.difficultyLabel, accent: false)
            tile(label: "EST. KCAL", value: "\(summary.estKcal)", accent: false)
        }
    }

    private func tile(label: String, value: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(label)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .tracking(1)
                .foregroundStyle(MonoColor.secondary)
            Text(value)
                .font(MonoFont.number(MonoTypeSize.headline2))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}

/// W1: Program Overview, numbered Core Objectives, and Required Equipment modules.
struct WorkoutBriefingSections: View {
    let summary: WorkoutEstimates.Summary
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack {
                    MonoLabel(text: "Program overview", color: MonoColor.secondary)
                    Spacer()
                    Button(expanded ? "LESS" : "MORE") { withAnimation { expanded.toggle() } }
                        .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
                }
                Text(summary.overview)
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.textPrimary)
                    .lineLimit(expanded ? nil : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onTapGesture { withAnimation { expanded.toggle() } }
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }

            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "Core objectives", color: MonoColor.secondary)
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    ForEach(Array(summary.objectives.enumerated()), id: \.offset) { index, objective in
                        HStack(alignment: .top, spacing: MonoSpacing.s8) {
                            Text("\(index + 1).")
                                .font(MonoFont.label(MonoTypeSize.label2))
                                .foregroundStyle(MonoColor.primary)
                            Text(objective)
                                .font(MonoFont.body(MonoTypeSize.label1))
                                .foregroundStyle(MonoColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
            }

            if !summary.equipment.isEmpty {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(text: "Required equipment", color: MonoColor.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: MonoSpacing.s8) {
                            ForEach(summary.equipment, id: \.self) { eq in
                                Text(eq.label)
                                    .font(MonoFont.mono(MonoTypeSize.label2))
                                    .tracking(1)
                                    .padding(.horizontal, MonoSpacing.s12)
                                    .padding(.vertical, MonoSpacing.s8)
                                    .foregroundStyle(MonoColor.textPrimary)
                                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                                    .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                            }
                        }
                    }
                }
            }
        }
    }
}

/// W2: Exercise target card with square thumbnail, mono targets, and #708090 coaching hint (G5).
struct TargetRow: View {
    let item: PlannedExercise

    private var assetName: String? { MediaAssets.exerciseThumbnail(forExerciseId: item.exerciseId) }

    var body: some View {
        HStack(alignment: .top, spacing: MonoSpacing.s12) {
            thumbnail
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text((item.exercise?.name ?? item.exerciseId).uppercased())
                    .font(MonoFont.display(MonoTypeSize.title))
                    .foregroundStyle(MonoColor.textPrimary)
                Text("\(item.sets) × \(item.repsTarget) @ \(item.loadKg > 0 ? Format.kg(item.loadKg) + " KG" : "— KG") · RPE \(Format.kg(item.rpeTarget))")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(item.loadKg > 0 ? MonoColor.primary : MonoColor.textPrimary)
                Text(item.reason)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                .foregroundStyle(MonoColor.secondary)
                .padding(.top, MonoSpacing.s4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let name = assetName, UIImage(named: name) != nil {
            Image(name)
                .resizable().scaledToFill()
                .frame(width: 52, height: 52).clipped()
        } else {
            ZStack {
                Rectangle().fill(MonoColor.surfaceLow)
                Text(WorkoutEstimates.equipmentBadge(for: item.exercise?.equipment))
                    .font(MonoFont.display(MonoTypeSize.title)).foregroundStyle(MonoColor.primary)
            }
            .frame(width: 52, height: 52)
        }
    }
}
