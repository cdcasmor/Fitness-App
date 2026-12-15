import DesignSystem
import SwiftUI

/// Stitch `workout_summary` hero check badge + oversized display title.
struct SummaryHeroHeader: View {
    let sessionLabel: String?

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            ZStack {
                Rectangle().fill(MonoColor.primary)
                Image(systemName: "checkmark")
                    .font(.system(size: MonoTypeSize.display3, weight: .bold))
                    .foregroundStyle(MonoColor.onPrimary)
            }
            .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                if let sessionLabel, !sessionLabel.isEmpty {
                    MonoLabel(text: "Session logged · \(sessionLabel)", color: MonoColor.primary)
                }
                Text("WORKOUT\nCOMPLETE")
                    .font(MonoFont.display(MonoTypeSize.display1))
                    .foregroundStyle(MonoColor.textPrimary)
                    .lineSpacing(2)
                Text("Great workout today. Here is your summary and next session targets:")
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.secondary)
            }
        }
    }
}

/// Stitch 2×2 telemetry stat card grid (`TIME`, `KG LIFTED`, `SETS`, `AVG RPE`).
struct SummaryStatGrid: View {
    let stats: WorkoutSummaryMetrics.Stats

    private let columns = [
        GridItem(.flexible(), spacing: MonoSpacing.s12),
        GridItem(.flexible(), spacing: MonoSpacing.s12),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: MonoSpacing.s12) {
            statTile(label: "TIME", value: stats.durationText, detail: "SESSION CLOCK")
            statTile(label: "KG LIFTED", value: stats.tonnageText, detail: "TOTAL VOLUME")
            statTile(label: "SETS", value: stats.setsText, detail: "COMPLETED")
            statTile(label: "AVG RPE", value: stats.avgRpeText, detail: "EFFORT INDEX")
        }
    }

    private func statTile(label: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            Text(label)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .tracking(1)
                .foregroundStyle(MonoColor.primary)
            Text(value)
                .font(MonoFont.number(MonoTypeSize.display3))
                .foregroundStyle(MonoColor.textPrimary)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            Text(detail)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .overlay(alignment: .leading) {
            Rectangle().fill(MonoColor.primary.opacity(0.6)).frame(width: 2)
        }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}

/// NSOD progression card showing logged performance, next-session target, and deterministic reason.
struct ProgressionResultCard: View {
    let result: WorkoutFinisher.Result

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            Text(result.name.uppercased())
                .font(MonoFont.display(MonoTypeSize.title))
                .foregroundStyle(MonoColor.textPrimary)
            HStack(spacing: MonoSpacing.s8) {
                MonoLabel(text: "DID", color: MonoColor.secondary)
                Text(result.did)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.textPrimary)
            }
            HStack(spacing: MonoSpacing.s8) {
                MonoLabel(text: "NEXT", color: MonoColor.primary)
                Text(result.next)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.primary)
            }
            Text(result.reason)
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}
