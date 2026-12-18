import DesignSystem
import SwiftData
import SwiftUI

/// R4-7 / F-03: Apple Health connect row, then the readiness dial once connected.
/// Fitness estimate only — never medical advice (AC9).
struct ReadinessSection: View {
    let logs: [WorkoutLog]
    /// Today: one line under the workout instead of the dial (design rule: five blocks, 18 Dec).
    var compact = false
    private let health = HealthService.shared
    @State private var showDetail = false
    @State private var stepsToday: Int?
    @Query private var profiles: [Profile]
    private var profile: Profile? { profiles.first }

    var body: some View {
        Group {
            if !health.isAvailable {
                EmptyView()
            } else if !health.isConnected {
                ConnectHealthRow { Task { await health.connect(); await refresh() } }
            } else {
                Button { showDetail = true } label: {
                    if compact {
                        ReadinessLine(score: health.result?.score, caption: caption, state: state)
                    } else {
                        ReadinessDialCard(state: state, caption: caption, detail: detail) { Task { await refresh() } }
                            .contentShape(RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    }
                }
                .buttonStyle(.plain)
                .accessibilityHint("Shows how readiness is calculated")
            }
        }
        .task { await refresh() }
        .sheet(isPresented: $showDetail) { ReadinessDetailView() }
    }

    private var state: CommandCenterMetrics.ReadinessState {
        CommandCenterMetrics.ReadinessState(
            isConnected: true,
            scorePercent: health.result?.score,
            strain: health.loadToday.map { "\(Int($0.rounded()))" } ?? "--",
            sleepArc: health.sleepMinutesToday.map { String(format: "%.1fh", $0 / 60) } ?? "--",
            hrv: health.hrvToday.map { "\(Int($0.rounded()))" } ?? "--"
        )
    }

    private var caption: String {
        guard let r = health.result else { return "Loading" }
        switch r.state {
        case .ready: return r.band?.rawValue.capitalized ?? "Ready"
        case .calibrating: return "Calibrating \(min(health.calibrationDays, Readiness.minBaselineDays))/\(Readiness.minBaselineDays)"
        case .unavailable: return "Connect Health"
        }
    }

    /// Short line under the dial (owner, 17 Dec: the long explanation moved to the detail sheet).
    private var detail: String {
        let goal = profile?.dailySteps ?? 7500
        let steps = stepsToday.map { "Steps today \($0.formatted()) / \(goal.formatted())" } ?? "Steps today —"
        return steps + " · Tap for details"
    }

    private func refresh() async {
        if health.isConnected { await health.connect() } // asks once for newly added types (heart rate, calories)
        stepsToday = await health.stepsToday()
        let ordered = logs.sorted { $0.startedAt < $1.startedAt }
        let rpe = ordered.compactMap { log -> Double? in
            log.sets.isEmpty ? nil : log.sets.map(\.rpe).reduce(0, +) / Double(log.sets.count)
        }
        await health.refresh(sessionRpe: rpe, logged: ordered.map { DateInterval(start: $0.startedAt, end: max($0.startedAt, $0.endedAt)) })
    }
}

/// "Readiness 82 % · Ready · sleep 7.2h · HRV 54 ›" — one tappable line.
private struct ReadinessLine: View {
    let score: Int?
    let caption: String
    let state: CommandCenterMetrics.ReadinessState

    var body: some View {
        HStack(spacing: MonoSpacing.s8) {
            Image(systemName: "heart.text.square").foregroundStyle(MonoColor.primary)
            Text(score.map { "Readiness \($0)%" } ?? "Readiness").font(MonoFont.label(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.textPrimary)
            Text("· \(caption) · sleep \(state.sleepArc) · HRV \(state.hrv)")
                .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary).lineLimit(1)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(MonoColor.secondary)
        }
        .padding(.horizontal, MonoSpacing.s12).frame(minHeight: 44)
        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .contentShape(Rectangle())
    }
}

/// NSOD v2: tells the user today's prescription was adjusted by readiness (D-35).
struct ReadinessAdjustBanner: View {
    let rule: ReadinessAdjust.Rule
    let score: Int?

    var body: some View {
        if rule != .none {
            HStack(spacing: MonoSpacing.s12) {
                Image(systemName: rule == .deload ? "arrow.down.heart" : "bolt.heart")
                    .font(.system(size: 18, weight: .semibold)).foregroundStyle(MonoColor.primary)
                Text(rule == .deload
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
