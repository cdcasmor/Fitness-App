import DesignSystem
import SwiftUI

/// Tap-through from the readiness dial (owner, 16 Dec): what the score is, how it's computed,
/// each signal today vs your own baseline, and what Strain, Sleep and HRV mean.
struct ReadinessDetailView: View {
    private let health = HealthService.shared
    @Environment(\.dismiss) private var dismiss

    private let signals: [(Readiness.Signal, String, String, String)] = [
        (.hrv, "Heart-rate variability", "35%", "Variation between heartbeats overnight. Higher than your normal usually means your nervous system has recovered."),
        (.sleep, "Sleep", "25%", "Minutes asleep last night (all sources merged). More than your normal helps recovery."),
        (.rhr, "Resting heart rate", "15%", "Lower than your normal is good; a raised resting HR often follows hard training, stress, illness or alcohol."),
        (.rpe, "Session effort", "15%", "How hard your last 3 sessions felt (RPE) vs your usual. Sessions feeling harder than normal pull the score down."),
        (.load, "Strain", "10%", "Other activity in the last day: outside workouts plus steps. A very active day lowers readiness for lifting."),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    header
                    explainer("How it's computed",
                              "Each signal is compared with your own last 28 days (not other people). Being above or below your normal moves the score. The weighted average becomes 0–100, where 75 is a normal day. Readiness needs 7 days of data before it shows a score.")
                    ForEach(signals, id: \.0) { sig in signalRow(sig) }
                    explainer("What it changes",
                              "Score ≤ 53 (Recover): today's weights drop 15%, sets and reps stay. A recovered score after your first 30 days can add one set. A deload week always wins.")
                    explainer("Not medical advice", "Readiness is a fitness estimate from your watch data. See Terms in Profile.")
                }
                .padding(MonoSpacing.s16)
            }
            .monoScreen()
            .navigationTitle("Readiness")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() }.foregroundStyle(MonoColor.primary) } }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(health.result?.score.map(String.init) ?? "--").font(MonoFont.display(MonoTypeSize.display1)).foregroundStyle(MonoColor.primary)
            Text(health.result?.band?.rawValue.capitalized ?? "Calibrating").font(MonoFont.display(MonoTypeSize.headline1))
                .foregroundStyle(MonoColor.textPrimary)
        }
    }

    private func signalRow(_ sig: (Readiness.Signal, String, String, String)) -> some View {
        let z = health.result?.z[sig.0]
        return VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            HStack {
                Text(sig.1).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                Text(sig.2).font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                Spacer()
                Text(z.map { $0 >= 0.5 ? "Better than normal" : ($0 <= -0.5 ? "Worse than normal" : "Normal") } ?? "No data")
                    .font(MonoFont.body(MonoTypeSize.label2))
                    .foregroundStyle(z.map { $0 >= 0.5 ? MonoColor.primary : MonoColor.secondary } ?? MonoColor.secondary)
            }
            Text(todayValue(sig.0)).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            Text(sig.3).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
        }
        .padding(MonoSpacing.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func todayValue(_ s: Readiness.Signal) -> String {
        switch s {
        case .hrv: health.hrvToday.map { "Today \(Int($0)) ms" } ?? "Today —"
        case .sleep: health.sleepMinutesToday.map { String(format: "Last night %.1f h", $0 / 60) } ?? "Last night —"
        case .load: health.loadToday.map { "Today \(Int($0)) strain points" } ?? "Today —"
        case .rhr, .rpe: health.result?.z[s].map { String(format: "%+.1f vs your normal", $0) } ?? "—"
        }
    }

    private func explainer(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(title).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            Text(body).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
        }
    }
}
