import DesignSystem
import SwiftUI

/// Top of the active workout (owner, 22 Dec): the big clock is the real workout time. While resting it shows
/// the rest against its target (amber once over). Under it, a thin bar shows how much of the workout was lifting,
/// with a tick where the plan expects it; heavy blocks with long rests are supposed to look mostly "rest".
struct SessionTelemetryStrip: View {
    let startedAt: Date
    /// Current rest, when one is running: when it started and when its target ends.
    let restStartedAt: Date?
    let restEnds: Date?
    /// Estimated seconds of lifting so far, and the planned lifting share (SessionRhythm).
    let liftingSeconds: Int
    let planShare: Double

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let elapsed = max(0, Int(ctx.date.timeIntervalSince(startedAt)))
            let share = SessionRhythm.share(lifting: liftingSeconds, elapsed: elapsed)
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack(alignment: .lastTextBaseline) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Workout").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                        Text(ActiveSessionMetrics.formatClock(elapsed))
                            .font(MonoFont.display(MonoTypeSize.display1))
                            .monospacedDigit()
                            .foregroundStyle(MonoColor.primary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        if let rest = restText(now: ctx.date) {
                            Text(rest.text).foregroundStyle(rest.over ? MonoColor.statusLow : MonoColor.textPrimary)
                        }
                        if let hr = WatchSessionBridge.shared.heartRate ?? HealthService.shared.liveHeartRate {
                            Text("Heart rate \(Int(hr.rounded())) BPM").foregroundStyle(MonoColor.secondary)
                        }
                    }
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .monospacedDigit()
                }
                rhythmBar(share: share)
            }
            .padding(.horizontal, MonoSpacing.s16)
            .padding(.vertical, MonoSpacing.s8)
            .background(MonoColor.bgBase)
        }
    }

    private func restText(now: Date) -> (text: String, over: Bool)? {
        guard let start = restStartedAt, let ends = restEnds else { return nil }
        let done = max(0, Int(now.timeIntervalSince(start)))
        let target = max(0, Int(ends.timeIntervalSince(start)))
        return ("Rest \(ActiveSessionMetrics.formatRest(done)) / \(ActiveSessionMetrics.formatRest(target))", done > target)
    }

    private func rhythmBar(share: Double) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(MonoColor.surfaceHigh)
                    Rectangle().fill(MonoColor.primary).frame(width: geo.size.width * share)
                    Rectangle().fill(MonoColor.textPrimary).frame(width: 2)
                        .offset(x: max(0, geo.size.width * planShare - 1))
                }
            }
            .frame(height: 4)
            Text("Lifting \(Int((share * 100).rounded()))% · plan ~\(Int((planShare * 100).rounded()))%")
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lifting \(Int((share * 100).rounded())) percent of the workout; plan about \(Int((planShare * 100).rounded())) percent")
    }
}
