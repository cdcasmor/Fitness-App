import DesignSystem
import SwiftUI
import UIKit

/// C2: Today's workout hero photo card with Stitch tags and overlaid display title.
struct TodayWorkoutHeroCard: View {
    let sessionLabel: String
    let goalTag: String
    let phaseTag: String
    let week: Int
    let exerciseCount: Int

    private var heroAssetName: String { MediaAssets.workoutHero(forSessionLabel: sessionLabel) }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if UIImage(named: heroAssetName) != nil {
                Image(heroAssetName)
                    .resizable()
                    .scaledToFill().allowsHitTesting(false)
                    .frame(maxWidth: .infinity, minHeight: 220, maxHeight: 240)
                    .clipShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            } else {
                Rectangle()
                    .fill(MonoColor.surfaceContainer)
                    .frame(maxWidth: .infinity, minHeight: 220, maxHeight: 240)
            }
            LinearGradient(
                colors: [MonoColor.bgBase.opacity(0.15), MonoColor.bgBase.opacity(0.75), MonoColor.bgBase],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack(spacing: MonoSpacing.s8) {
                    tagChip(goalTag, highlighted: true)
                    tagChip(phaseTag, highlighted: false)
                    tagChip(String(format: "W%02d", week), highlighted: false)
                }
                Text(sessionLabel.uppercased())
                    .font(MonoFont.display(MonoTypeSize.display2))
                    .foregroundStyle(MonoColor.textPrimary)
                HStack {
                    MonoLabel(text: "\(exerciseCount) EXERCISES · TAP TO LAUNCH", color: MonoColor.primary)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: MonoTypeSize.label1, weight: .bold))
                        .foregroundStyle(MonoColor.primary)
                }
            }
            .padding(MonoSpacing.s12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func tagChip(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .font(MonoFont.mono(MonoTypeSize.label3))
            .tracking(1)
            .padding(.horizontal, MonoSpacing.s8)
            .padding(.vertical, MonoSpacing.s4)
            .foregroundStyle(highlighted ? MonoColor.onPrimary : MonoColor.textPrimary)
            .background(highlighted ? MonoColor.primary : MonoColor.surfaceContainer.opacity(0.9), in: Capsule())
    }
}

/// C5: Segmented weekly progress bar with M–S day letters.
struct WeekCadenceCard: View {
    let segments: [CommandCenterMetrics.DaySegment]
    let completedCount: Int
    let daysPerWeek: Int

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                MonoLabel(text: "WEEKLY TARGET", color: MonoColor.secondary)
                Spacer()
                MonoLabel(text: "\(completedCount) / \(daysPerWeek) SESSIONS", color: MonoColor.primary)
            }
            HStack(spacing: MonoSpacing.s4) {
                ForEach(segments) { seg in
                    VStack(spacing: MonoSpacing.s4) {
                        Capsule()
                            .fill(seg.isCompleted ? MonoColor.primary : (seg.isToday ? MonoColor.surfaceHigh : MonoColor.surfaceHighest))
                            .frame(height: 10)
                        Text(seg.letter)
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(seg.isCompleted || seg.isToday ? MonoColor.primary : MonoColor.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }
}
