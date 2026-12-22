import DesignSystem
import SwiftUI

/// Compact Command Center card linking to the F-20 Weekly Insights summary screen.
struct WeeklyInsightsCard: View {
    let snapshot: WeeklyInsightsMetrics.Snapshot

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "WEEKLY REVIEW · \(snapshot.weekLabel.uppercased())", color: MonoColor.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                    .foregroundStyle(MonoColor.secondary)
            }
            Text(snapshot.fallbackNarrative.headline)
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
            HStack(spacing: MonoSpacing.s16) {
                statChip("SESSIONS", "\(snapshot.sessionsCompleted)/\(snapshot.sessionsPlanned)")
                statChip("HARD SETS", "\(snapshot.hardSets)")
                statChip("NUTRITION", "\(snapshot.nutritionOnTargetDays)/\(snapshot.days)D")
            }
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .monoGlassTile()
    }

    private func statChip(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text(label).font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
            Text(value).font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
        }
    }
}

/// F-20 Weekly Insights summary screen: deterministic 7-day metrics + Gemini narrative coach.
struct WeeklyInsightsView: View {
    let snapshot: WeeklyInsightsMetrics.Snapshot
    @State private var narrative: AiInsightsClient.Narrative?
    @State private var busy = false
    @State private var statusNote: String?

    private var displayedNarrative: AiInsightsClient.Narrative {
        narrative ?? snapshot.fallbackNarrative
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: snapshot.weekLabel, color: MonoColor.primary)
                    MonoHeading(text: "Weekly insights", size: MonoTypeSize.display2)
                }

                metricsGrid
                narrativeCard
                if !snapshot.prs.isEmpty { prsSection }

                SecondaryButton(title: busy ? "Refreshing insights..." : "Refresh AI summary") {
                    Task { await loadNarrative() }
                }
                .disabled(busy)
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .task {
            if let cached = InsightsNarrativeCache.load(for: snapshot) { narrative = cached } else { await loadNarrative() }
        }
    }

    private var metricsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: MonoSpacing.s12) {
            metricTile("ADHERENCE", "\(snapshot.adherencePct)%", sub: "\(snapshot.sessionsCompleted)/\(snapshot.sessionsPlanned) SESSIONS\(snapshot.inProgress ? " SO FAR" : snapshot.dropped > 0 ? " · \(snapshot.dropped) DROPPED" : "")", accent: true)
            metricTile("HARD SETS", "\(snapshot.hardSets)", sub: snapshot.hardSetsDeltaLabel, accent: false)
            metricTile("AVG EFFORT", snapshot.averageRpe.map { String(format: "RPE %.1f", $0) } ?? "—", sub: "LOGGED SETS", accent: false)
            metricTile("FUEL ON TARGET", "\(snapshot.nutritionOnTargetDays)/\(snapshot.days)", sub: "\(snapshot.nutritionConsistencyPct)% CONSISTENCY", accent: false)
        }
    }

    private func metricTile(_ label: String, _ value: String, sub: String, accent: Bool) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: label, color: MonoColor.secondary)
            Text(value)
                .font(MonoFont.number(MonoTypeSize.headline1))
                .foregroundStyle(accent ? MonoColor.primary : MonoColor.textPrimary)
            Text(sub)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .monoGlassTile()
    }

    private var narrativeCard: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                AILabel(text: narrative == nil ? "Summary" : "Weekly brief", color: MonoColor.primary)
                Spacer()
                if busy { ProgressView().tint(MonoColor.primary) }
            }
            Text(displayedNarrative.headline)
                .font(MonoFont.display(MonoTypeSize.headline2))
                .foregroundStyle(MonoColor.textPrimary)
            Text(displayedNarrative.summary)
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.secondary)
            ForEach(displayedNarrative.highlights, id: \.self) { bullet in
                HStack(alignment: .top, spacing: MonoSpacing.s8) {
                    Rectangle().fill(MonoColor.primary).frame(width: 4, height: 4).padding(.top, 7)
                    Text(bullet).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                }
            }
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                MonoLabel(text: snapshot.inProgress ? "FOCUS" : "NEXT WEEK FOCUS", color: MonoColor.secondary)
                Text(displayedNarrative.focusNextWeek)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
            }
            .padding(MonoSpacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))

            if let statusNote {
                Text(statusNote).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }

    private var prsSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                MonoLabel(text: "Lifts this week (est. 1RM)", color: MonoColor.secondary)
                Spacer()
                if let label = snapshot.liftsImprovedLabel { MonoLabel(text: label, color: MonoColor.primary) }
            }
            ForEach(snapshot.prs) { pr in
                HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s8) {
                    Text(pr.name).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                    Spacer()
                    Text("\(Format.kg(pr.e1rmKg)) kg").font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                    Text(Self.changeText(pr.changeKg))
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(Self.changeColor(pr.changeKg))
                        .frame(minWidth: 64, alignment: .trailing)
                }
                .padding(MonoSpacing.s12)
                .monoGlassTile()
                .accessibilityElement(children: .combine)
            }
        }
    }

    static func changeText(_ change: Double?) -> String {
        guard let change else { return "FIRST TIME" }
        if abs(change) < WeeklyLiftProgress.noiseKg { return "SAME" }
        return change > 0 ? "↑ \(Format.kg(change))" : "↓ \(Format.kg(-change))"
    }

    private static func changeColor(_ change: Double?) -> Color {
        guard let change, abs(change) >= WeeklyLiftProgress.noiseKg else { return MonoColor.secondary }
        return change > 0 ? MonoColor.primary : MonoColor.statusLow
    }

    private func loadNarrative() async {
        busy = true
        statusNote = nil
        defer { busy = false }
        do {
            let res = try await AiInsightsClient().fetchInsights(snapshot: snapshot)
            narrative = res.narrative
            InsightsNarrativeCache.save(res.narrative, for: snapshot)
        } catch AiAuthError.signedOut {
            statusNote = AiAuthError.signedOut.localizedDescription
        } catch {
            statusNote = "Offline — showing deterministic summary from your local logs."
        }
    }
}
