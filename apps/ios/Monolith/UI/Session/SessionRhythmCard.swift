import DesignSystem
import SwiftUI

/// Summary card (22 Dec): how the workout's time was spent, and whether rests matched the plan.
struct SessionRhythmCard: View {
    let report: SessionRhythm.Report

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            Text("Rhythm").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            if let avg = report.averageRestSeconds {
                Text("Avg rest \(ActiveSessionMetrics.formatRest(avg)) · plan \(ActiveSessionMetrics.formatRest(report.plannedRestSeconds))")
                    .font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
            }
            Text("Lifting \(percent(report.liftingShare)) of the workout · plan ~\(percent(report.planShare))")
                .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            if let verdict = report.restVerdict {
                Text(verdict).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            if let gap = report.longGapSeconds {
                Text("Longest break \(gap / 60) min.")
                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.statusLow)
            }
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func percent(_ v: Double) -> String { "\(Int((v * 100).rounded()))%" }
}
