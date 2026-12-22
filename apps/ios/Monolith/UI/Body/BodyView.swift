import DesignSystem
import SwiftUI

/// Body tracking (D-55): weight trend, measurements, goal + pace, private progress photos.
struct BodyView: View {
    @Bindable var profile: Profile
    @State private var entries = BodyLogStore.shared.entries()
    @State private var targets = BodyLogStore.shared.targets()
    @State private var editing: BodyLogEntry?
    @State private var showTargets = false
    @State private var showPhotoCheckIn = false
    @State private var metric: BodyMetric = .weight

    private var weights: [(Date, Double)] { entries.compactMap { e in e.weightKg.map { (e.date, $0) } } }
    private var pace: BodyTrend.Pace {
        BodyTrend.pace(weights: weights, ratePctBw: profile.weeklyRatePctBw, targetKg: targets.weightKg)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    NavigationLink { BodyGoalSettingsView(profile: profile) } label: {
                        MonoLabel(text: profile.bodyGoal.label + " · CHANGE", color: MonoColor.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Change your body goal and nutrition targets")
                    MonoHeading(text: "Body", size: MonoTypeSize.display2)
                }
                BodyGoalPaceCard(goal: profile.bodyGoal, pace: pace, targets: targets,
                                 latestWeight: weights.last?.1, mismatch: mismatch) { showTargets = true }
                BodyTrendCard(entries: entries, metric: $metric)
                HStack(spacing: MonoSpacing.s8) {
                    PrimaryButton(title: "Log") { editing = BodyLogEntry(date: .now, weightKg: weights.last?.1) }
                    Button { showPhotoCheckIn = true } label: {
                        Label("Photos", systemImage: "camera")
                            .font(MonoFont.label(MonoTypeSize.body))
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .foregroundStyle(MonoColor.textPrimary)
                            .background(MonoColor.surfaceContainer, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                BodyLatestGrid(entries: entries)
                ProgressPhotosSection()
                BodyLogList(entries: entries.reversed(), onEdit: { editing = $0 },
                            onDelete: { BodyLogStore.shared.delete(id: $0.id) })
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .onReceive(NotificationCenter.default.publisher(for: BodyLogStore.didChange)) { _ in reload() }
        .sheet(item: $editing) { entry in
            BodyLogSheet(entry: entry) { saved in
                BodyLogStore.shared.upsert(saved)
                if let w = saved.weightKg, saved.date >= (weights.last?.0 ?? .distantPast) {
                    profile.weightKg = w
                    profile.updatedAt = .now
                }
            }
        }
        .sheet(isPresented: $showTargets) {
            NavigationStack { BodyGoalSettingsView(profile: profile) }
        }
        .fullScreenCover(isPresented: $showPhotoCheckIn) {
            BodyCompFlowView(week: profile.week, weightKg: profile.weightKg) { showPhotoCheckIn = false }
        }
    }

    /// D-74: the target decides the goal; say so when the saved goal points elsewhere.
    private var mismatch: String? {
        guard let current = weights.last?.1,
              let r = GoalFromTarget.resolve(currentKg: current, currentBfPct: entries.last(where: { $0.bfPct != nil })?.bfPct,
                                             targetKg: targets.weightKg, targetBfPct: targets.bfPct,
                                             preferredRate: profile.weeklyRatePctBw),
              r.goal != profile.bodyGoal else { return nil }
        let pace = r.ratePctBw == 0 ? "" : String(format: " at %+.2g%% a week", r.ratePctBw)
        return "Your target needs \(r.goal.label)\(pace), but your goal is \(profile.bodyGoal.label)."
    }

    private func reload() {
        entries = BodyLogStore.shared.entries()
        targets = BodyLogStore.shared.targets()
    }
}

enum BodyMetric: String, CaseIterable, Identifiable {
    case weight = "Weight", bodyFat = "Body fat", waist = "Waist"
    var id: String { rawValue }

    var unit: String {
        switch self {
        case .weight: "KG"
        case .bodyFat: "%"
        case .waist: "CM"
        }
    }

    func value(_ e: BodyLogEntry) -> Double? {
        switch self {
        case .weight: e.weightKg
        case .bodyFat: e.bfPct
        case .waist: e.waistCm
        }
    }
}
