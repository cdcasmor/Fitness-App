import DesignSystem
import SwiftUI


/// NSOD v2: tells the user today's prescription was adjusted by readiness (D-35).
struct ReadinessAdjustBanner: View {
    let rule: ReadinessAdjust.Rule
    let score: Int?
    var easing = false

    var body: some View {
        if rule != .none {
            HStack(spacing: MonoSpacing.s12) {
                Image(systemName: rule == .deload ? "arrow.down.heart" : "bolt.heart")
                    .font(.system(size: 18, weight: .semibold)).foregroundStyle(MonoColor.primary)
                Text(easing
                     ? "Easing back in: loads are 15% lighter today. Sets and reps unchanged."
                     : rule == .deload
                     ? "Readiness \(score ?? 0): loads are 15% lighter today. Sets and reps unchanged."
                     : "Readiness \(score ?? 0): you're well recovered, so each exercise gets one extra set today.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            }
            .padding(MonoSpacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
    }
}
