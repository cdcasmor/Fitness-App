import DesignSystem
import SwiftUI

/// R4-7 / F-03: Apple Health connect row, then the readiness dial once connected.
/// Fitness estimate only — never medical advice (AC9).
struct ReadinessSection: View {
    let logs: [WorkoutLog]
    private let health = HealthService.shared

    var body: some View {
        Group {
            if !health.isAvailable {
                EmptyView()
            } else if !health.isConnected {
                ConnectHealthRow { Task { await health.connect(); await refresh() } }
            } else {
                ReadinessDialCard(state: state, caption: caption, detail: detail) { Task { await refresh() } }
            }
        }
        .task { await refresh() }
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

    private var detail: String {
        guard let r = health.result, r.state == .ready else {
            return "Learning your baseline. Wear your Watch to sleep; readiness appears after 7 days of data."
        }
        let drivers = r.reasons.isEmpty ? "All signals near your normal" : r.reasons.joined(separator: ", ")
        let effect = r.deload ? " A lighter day (−15%) is suggested." : ""
        return "\(drivers).\(effect) Fitness estimate, not medical advice."
    }

    private func refresh() async {
        let ordered = logs.sorted { $0.startedAt < $1.startedAt }
        let rpe = ordered.compactMap { log -> Double? in
            log.sets.isEmpty ? nil : log.sets.map(\.rpe).reduce(0, +) / Double(log.sets.count)
        }
        await health.refresh(sessionRpe: rpe, logged: ordered.map { DateInterval(start: $0.startedAt, end: max($0.startedAt, $0.endedAt)) })
    }
}
