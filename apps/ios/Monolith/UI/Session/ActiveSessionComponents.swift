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
            HStack {
                HStack(spacing: MonoSpacing.s4) {
                    Rectangle().fill(MonoColor.primary).frame(width: 6, height: 6)
                    Text("HR -- BPM")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.textPrimary)
                }
                Spacer()
                Text("ELAPSED \(ActiveSessionMetrics.formatClock(elapsed))")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
                Spacer()
                Text("ACTIVE \(ActiveSessionMetrics.formatClock(active))")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.primary)
            }
            .padding(.horizontal, MonoSpacing.s16)
            .padding(.vertical, MonoSpacing.s8)
            .background(MonoColor.surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(MonoColor.surfaceHighest).frame(height: 1)
            }
        }
    }
}

/// A1: Bracketed session tags (`[ WEEK 01 ] [ DAY 01 ]`) and oversized display title.
struct SessionTitleHeader: View {
    let label: String
    let week: Int
    let day: Int
    let completedSets: Int
    let totalSets: Int

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack(spacing: MonoSpacing.s8) {
                bracketChip(String(format: "[ WEEK %02d ]", week))
                bracketChip(String(format: "[ DAY %02d ]", day))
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
            .font(MonoFont.mono(MonoTypeSize.label2))
            .tracking(1)
            .foregroundStyle(MonoColor.textPrimary)
            .padding(.horizontal, MonoSpacing.s8)
            .padding(.vertical, MonoSpacing.s4)
            .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
                Button(action: onSkip) {
                    Text("SKIP")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.textPrimary)
                        .padding(.horizontal, MonoSpacing.s12)
                        .padding(.vertical, MonoSpacing.s8)
                        .background(MonoColor.bgBase)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
