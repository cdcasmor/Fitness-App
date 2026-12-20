import DesignSystem
import SwiftUI
import UIKit

/// G4: Stitch top app bar for Library tab.
struct LibraryTopBar: View {
    let initials: String
    let onActionTap: () -> Void

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            Button(action: onActionTap) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: MonoTypeSize.title, weight: .semibold))
                    .foregroundStyle(MonoColor.textPrimary)
                    .frame(width: 36, height: 36)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .buttonStyle(.plain)

            Text("MONOLITH")
                .font(MonoFont.display(MonoTypeSize.headline2))
                .foregroundStyle(MonoColor.primary)
                .tracking(-0.5)

            Spacer()

            Text(initials)
                .font(MonoFont.mono(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.textPrimary)
                .frame(width: 36, height: 36)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous).stroke(MonoColor.primary, lineWidth: 1.5))
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s8)
        .background(MonoColor.bgBase)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MonoColor.surfaceHighest).frame(height: 1)
        }
    }
}

/// L2: Workout hero card in Library (Completed / Today / Upcoming).
struct LibraryTodayHeroCard: View {
    let sessionLabel: String
    let week: Int
    let exerciseCount: Int
    var badgeText: String = "TODAY'S WORKOUT"
    var secondaryBadge: String? = nil
    var subtitle: String? = nil
    var highlighted: Bool = true

    private var heroAsset: String { MediaAssets.workoutHero(forSessionLabel: sessionLabel) }
    private var resolvedSecondary: String { secondaryBadge ?? String(format: "WEEK %02d", week) }
    private var resolvedSubtitle: String { subtitle ?? "\(exerciseCount) EXERCISES · ACTIVE BLOCK" }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if UIImage(named: heroAsset) != nil {
                Image(heroAsset)
                    .resizable()
                    .scaledToFill().allowsHitTesting(false)
                    .frame(maxWidth: .infinity, minHeight: 184, maxHeight: 204)
                    .clipped()
            } else {
                Rectangle()
                    .fill(MonoColor.surfaceContainer)
                    .frame(maxWidth: .infinity, minHeight: 184, maxHeight: 204)
            }
            LinearGradient(
                colors: [MonoColor.bgBase.opacity(0.15), MonoColor.bgBase.opacity(0.8), MonoColor.bgBase],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack(spacing: MonoSpacing.s8) {
                    badge(badgeText, highlighted: highlighted)
                    badge(resolvedSecondary, highlighted: false)
                }
                Text(sessionLabel.uppercased())
                    .font(MonoFont.display(MonoTypeSize.display2))
                    .foregroundStyle(MonoColor.textPrimary)
                HStack {
                    MonoLabel(text: resolvedSubtitle, color: highlighted ? MonoColor.primary : MonoColor.secondary)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: MonoTypeSize.label1, weight: .bold))
                        .foregroundStyle(highlighted ? MonoColor.primary : MonoColor.secondary)
                }
            }
            .padding(MonoSpacing.s12)
        }
        .clipShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func badge(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .font(MonoFont.mono(MonoTypeSize.label3))
            .tracking(1)
            .padding(.horizontal, MonoSpacing.s8)
            .padding(.vertical, MonoSpacing.s4)
            .foregroundStyle(highlighted ? MonoColor.onPrimary : MonoColor.textPrimary)
            .background(highlighted ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
            .overlay(Capsule().stroke(highlighted ? MonoColor.primary : Color.clear, lineWidth: 1.5))
    }
}

/// L3: Protocol row with square thumbnail and mono tags.
struct ProtocolRowCard: View {
    let item: LibraryCatalog.ProtocolItem
    let isActiveToday: Bool

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            squareThumb(assetName: item.heroAsset, fallbackBadge: item.category == .endurance ? "END" : "STR")
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(item.title.uppercased())
                    .font(MonoFont.display(MonoTypeSize.headline2))
                    .foregroundStyle(MonoColor.textPrimary)
                Text(item.tagSummary)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .tracking(0.8)
                    .foregroundStyle(isActiveToday ? MonoColor.primary : MonoColor.secondary)
                Text(item.subtitle)
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: MonoTypeSize.label1, weight: .semibold))
                .foregroundStyle(MonoColor.secondary)
        }
        .padding(MonoSpacing.s12)
        .monoGlassTile()
        .overlay(alignment: .leading) {
            if isActiveToday { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        }
    }
}

/// L5: Exercise row with square thumbnail (bundled asset or technical monogram fallback).
struct ExerciseRowCard: View {
    let exercise: Exercise

    private var assetName: String? { MediaAssets.exerciseThumbnail(forExerciseId: exercise.id) }

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            squareThumb(
                assetName: assetName,
                fallbackBadge: LibraryCatalog.equipmentBadge(for: exercise.equipment)
            )
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(exercise.name.uppercased())
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
                Text("\(exercise.pattern.label) · \(exercise.equipment.label)")
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                .foregroundStyle(MonoColor.secondary)
        }
        .padding(MonoSpacing.s12)
        .monoGlassTile()
    }
}

/// Shared 52×52 square thumbnail renderer for Library rows (0 px radius, pure tokens).
@ViewBuilder
func squareThumb(assetName: String?, fallbackBadge: String) -> some View {
    if let name = assetName, UIImage(named: name) != nil {
        Image(name)
            .resizable()
            .scaledToFill().allowsHitTesting(false)
            .frame(width: 52, height: 52)
            .clipShape(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
    } else {
        ZStack {
            RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous)
                .fill(MonoColor.surfaceLow)
            Text(fallbackBadge)
                .font(MonoFont.display(MonoTypeSize.title))
                .foregroundStyle(MonoColor.primary)
        }
        .frame(width: 52, height: 52)
    }
}
