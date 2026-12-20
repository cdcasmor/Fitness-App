import DesignSystem
import SwiftUI

/// A1: Persistent top telemetry strip (`HR · ELAPSED · ACTIVE`) matching Stitch `active_session`.
struct SessionTelemetryStrip: View {
    let startedAt: Date
    let restSecondsAccumulated: Int

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let elapsed = max(0, Int(ctx.date.timeIntervalSince(startedAt)))
            let active = ActiveSessionMetrics.activeSeconds(elapsed: elapsed, accumulatedRest: restSecondsAccumulated)
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Workout time").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                    Text(ActiveSessionMetrics.formatClock(active))
                        .font(MonoFont.display(MonoTypeSize.display1))
                        .monospacedDigit()
                        .foregroundStyle(MonoColor.primary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Elapsed \(ActiveSessionMetrics.formatClock(elapsed))")
                    if let hr = WatchSessionBridge.shared.heartRate ?? HealthService.shared.liveHeartRate {
                        Text("Heart rate \(Int(hr.rounded())) BPM")
                    }
                }
                .font(MonoFont.mono(MonoTypeSize.label1))
                .monospacedDigit()
                .foregroundStyle(MonoColor.secondary)
            }
            .padding(.horizontal, MonoSpacing.s16)
            .padding(.vertical, MonoSpacing.s8)
            .background(MonoColor.bgBase)
        }
    }
}

/// A1: Week / day chips and oversized display title.
struct SessionTitleHeader: View {
    let label: String
    let week: Int
    let day: Int
    let completedSets: Int
    let totalSets: Int

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack(spacing: MonoSpacing.s8) {
                bracketChip("Week \(week)")
                bracketChip("Day \(day)")
                Spacer()
                Text("\(completedSets)/\(totalSets) SETS")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(completedSets > 0 ? MonoColor.primary : MonoColor.secondary)
            }
            MonoHeading(text: label, size: MonoTypeSize.display1)
        }
    }

    private func bracketChip(_ text: String) -> some View {
        Text(text)
            .font(MonoFont.body(MonoTypeSize.label1))
            .foregroundStyle(MonoColor.textPrimary)
            .padding(.horizontal, MonoSpacing.s12)
            .padding(.vertical, MonoSpacing.s4)
            .background(MonoColor.surfaceContainer, in: Capsule())
    }
}

/// Stitch inline rest timer card (`REST 02:12` + `+15s` + `SKIP`).
struct RestTimerBar: View {
    let restEnds: Date
    let onAdd15s: () -> Void
    let onSkip: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let left = max(0, Int(restEnds.timeIntervalSince(ctx.date)))
            HStack(spacing: MonoSpacing.s8) {
                Rectangle()
                    .fill(MonoColor.primary)
                    .frame(width: 8, height: 8)
                Text(left > 0 ? "REST \(ActiveSessionMetrics.formatRest(left))" : "REST DONE · GO")
                    .font(MonoFont.display(MonoTypeSize.headline2))
                    .foregroundStyle(left > 0 ? MonoColor.textPrimary : MonoColor.primary)
                Spacer()
                Button(action: onAdd15s) {
                    Text("+15S")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.textPrimary)
                        .padding(.horizontal, MonoSpacing.s12)
                        .padding(.vertical, MonoSpacing.s8)
                        .background(MonoColor.surfaceHighest, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                }
                .buttonStyle(.plain)
                Button(action: onSkip) {
                    Text("SKIP")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.textPrimary)
                        .padding(.horizontal, MonoSpacing.s12)
                        .padding(.vertical, MonoSpacing.s8)
                        .background(MonoColor.bgBase)
                }
                .buttonStyle(.plain)
            }
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
    }
}

/// Optional mobility warm-up card when selected in PreCheckInSheet.
struct MobilityCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "Mobility set · 6 min", color: MonoColor.primary)
            ForEach(PreCheckInSheet.mobility, id: \.self) { item in
                Text("▸ \(item.uppercased())")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}

/// Block header row displaying block title and estimated duration for non-skipped exercises.
struct SessionBlockHeader: View {
    let block: Int
    let exercises: [ActiveSessionModel.ExerciseDraft]

    var body: some View {
        let specs = exercises.filter { !$0.skipped }.map { ex in
            WorkoutEstimates.SlotSpec(
                block: ex.planned.block, sets: ex.sets.count,
                rpeTarget: ex.planned.rpeTarget, equipment: ex.planned.exercise?.equipment
            )
        }
        HStack {
            MonoLabel(text: ActiveSessionMetrics.blockTitle(for: block), color: MonoColor.secondary)
            Spacer()
            MonoLabel(text: "\(WorkoutEstimates.blockDurationMinutes(for: specs)) MIN", color: MonoColor.primary)
        }
    }
}

/// Small labelled button in an exercise card header (HOW, SWAP, SKIP, DO NEXT).
struct SessionHeaderAction: View {
    let icon: String
    let label: String
    let accent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: MonoSpacing.s4) {
                Image(systemName: icon).font(.system(size: MonoTypeSize.label3, weight: .semibold))
                Text(label)
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .foregroundStyle(accent ? MonoColor.primary : MonoColor.secondary)
            .padding(.horizontal, MonoSpacing.s8)
            .frame(minHeight: 36)
            .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
