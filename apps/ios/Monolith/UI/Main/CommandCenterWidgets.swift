import DesignSystem
import SwiftUI
import UIKit

/// C1: Readiness circular dial + 3 telemetry tiles (STRAIN / SLEEP ARC / HRV).
/// Greyed with "CONNECT HEALTH" until Apple Health integration ships in M5.
struct ReadinessDialCard: View {
    let state: CommandCenterMetrics.ReadinessState
    let onConnectTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            HStack(alignment: .center, spacing: MonoSpacing.s16) {
                dialGauge
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(
                        text: state.isConnected ? "SYSTEM READY" : "BIOMETRIC SYNC OFFLINE",
                        color: state.isConnected ? MonoColor.primary : MonoColor.secondary
                    )
                    Text(state.isConnected
                         ? "Daily readiness from HRV, sleep arc and training strain."
                         : "Connect Apple Health to unlock readiness scoring and auto-deloads.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(action: onConnectTap) {
                        HStack(spacing: MonoSpacing.s4) {
                            Image(systemName: state.isConnected ? "heart.fill" : "heart.text.square")
                                .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                            Text(state.statusBadge)
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .tracking(1)
                        }
                        .padding(.horizontal, MonoSpacing.s8)
                        .padding(.vertical, MonoSpacing.s4)
                        .foregroundStyle(state.isConnected ? MonoColor.onPrimary : MonoColor.textPrimary)
                        .background(state.isConnected ? MonoColor.primary : MonoColor.surfaceHighest)
                        .overlay(Rectangle().stroke(state.isConnected ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: MonoSpacing.s8) {
                statTile(label: "STRAIN", value: state.strain)
                statTile(label: "SLEEP ARC", value: state.sleepArc)
                statTile(label: "HRV", value: state.hrv)
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(state.isConnected ? MonoColor.primary : MonoColor.outlineGhost)
                .frame(width: 2)
        }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private var dialGauge: some View {
        ZStack {
            Circle().stroke(MonoColor.surfaceHighest, lineWidth: 10)
            Circle()
                .trim(from: 0, to: state.isConnected ? state.dialFraction : 0.72)
                .stroke(state.isConnected ? MonoColor.primary : MonoColor.outlineGhost,
                        style: StrokeStyle(lineWidth: 10, lineCap: .butt))
                .rotationEffect(.degrees(-90))
            VStack(spacing: MonoSpacing.s4) {
                Text(state.dialLabel)
                    .font(MonoFont.display(MonoTypeSize.display3))
                    .foregroundStyle(state.isConnected ? MonoColor.textPrimary : MonoColor.secondary)
                Text("READY").font(MonoFont.mono(MonoTypeSize.label3)).tracking(1).foregroundStyle(MonoColor.secondary)
            }
        }
        .frame(width: 112, height: 112)
    }

    private func statTile(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(label)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .tracking(1)
                .foregroundStyle(MonoColor.secondary)
            Text(value)
                .font(MonoFont.display(MonoTypeSize.headline2))
                .foregroundStyle(state.isConnected ? MonoColor.textPrimary : MonoColor.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s8)
        .background(MonoColor.surfaceLow)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}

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
                    .scaledToFill()
                    .frame(maxWidth: .infinity, minHeight: 220, maxHeight: 240)
                    .clipped()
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
        .overlay(alignment: .leading) {
            Rectangle().fill(MonoColor.primary).frame(width: 2)
        }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func tagChip(_ text: String, highlighted: Bool) -> some View {
        Text(text)
            .font(MonoFont.mono(MonoTypeSize.label3))
            .tracking(1)
            .padding(.horizontal, MonoSpacing.s8)
            .padding(.vertical, MonoSpacing.s4)
            .foregroundStyle(highlighted ? MonoColor.onPrimary : MonoColor.textPrimary)
            .background(highlighted ? MonoColor.primary : MonoColor.surfaceContainer.opacity(0.9))
            .overlay(Rectangle().stroke(highlighted ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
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
                        Rectangle()
                            .fill(seg.isCompleted ? MonoColor.primary : MonoColor.surfaceHighest)
                            .frame(height: 10)
                            .overlay(
                                Rectangle().stroke(
                                    seg.isToday ? MonoColor.primary : MonoColor.outlineGhost,
                                    lineWidth: seg.isToday ? 1.5 : 0.5
                                )
                            )
                        Text(seg.letter)
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(seg.isCompleted || seg.isToday ? MonoColor.primary : MonoColor.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}
