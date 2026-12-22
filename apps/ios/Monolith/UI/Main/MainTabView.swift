import DesignSystem
import SwiftData
import SwiftUI

/// Four tabs (approved 18 Dec): TODAY · TRAIN · FUEL · PROGRESS. Profile and settings sit behind the avatar
/// on every tab (`AvatarMenuButton`).
/// Restores an in-progress workout snapshot across app kill & relaunch (C3).
struct MainTabView: View {
    @Bindable var profile: Profile
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @State private var resumedSession: ActiveSessionModel?
    @State private var pendingSnapshot: ActiveSessionSnapshot?
    @State private var confirmDiscardPending = false
    @AppStorage(ProgramPreviewSheet.pendingKey) private var programPreviewPending = false

    init(profile: Profile) {
        self.profile = profile
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(MonoColor.bgBase)
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView {
                Tab("TODAY", systemImage: "sun.max") {
                    NavigationStack { CommandCenterView(profile: profile) }
                }
                Tab("TRAIN", systemImage: "dumbbell") {
                    NavigationStack { LibraryView(profile: profile) }
                }
                Tab("FUEL", systemImage: "fork.knife") {
                    NavigationStack { NutritionView(profile: profile) }
                }
                Tab("PROGRESS", systemImage: "chart.line.uptrend.xyaxis") {
                    NavigationStack { ProgressHubView(profile: profile) }
                }
            }
            .tint(MonoColor.primary)

            if let snap = pendingSnapshot, resumedSession == nil {
                resumeBanner(snap)
                    .padding(.horizontal, MonoSpacing.s16)
                    .padding(.bottom, 64)
            }
        }
        .onAppear {
            refreshPendingSnapshot()
            WatchSessionBridge.shared.activateIfNeeded() // ready before a workout asks the watch to start
        }
        .sheet(isPresented: $programPreviewPending) { ProgramPreviewSheet(profile: profile) }
        .fullScreenCover(item: $resumedSession) { model in
            ActiveSessionView(model: model, profile: profile) {
                resumedSession = nil
                refreshPendingSnapshot()
            }
        }
        .confirmationDialog("Discard your unfinished workout? Logged sets won't be saved.",
                            isPresented: $confirmDiscardPending, titleVisibility: .visible) {
            Button("Discard workout", role: .destructive) {
                ActiveSessionStore.shared.clear()
                WorkoutReminders.shared.cancelRestEnd()
                WorkoutLiveActivityManager.end()
                pendingSnapshot = nil
            }
        }
    }

    private func resumeBanner(_ snapshot: ActiveSessionSnapshot) -> some View {
        let done = snapshot.exercises.filter { !$0.skipped }.reduce(0) { $0 + $1.sets.filter(\.done).count }
        return HStack(spacing: MonoSpacing.s12) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                MonoLabel(text: "WORKOUT IN PROGRESS", color: MonoColor.primary)
                Text("\(snapshot.label) · \(done) SETS DONE")
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
            }
            Spacer()
            Button("DISCARD") { confirmDiscardPending = true }
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
            Button("RESUME") {
                if let model = ActiveSessionModel.restore(from: snapshot, planned: planned, fallbackUnits: profile.units) {
                    resumedSession = model
                    WatchWorkoutLauncher.start(.traditionalStrengthTraining) // a resumed workout continues on the watch
                } else {
                    ActiveSessionStore.shared.clear()
                    WorkoutLiveActivityManager.end()
                    pendingSnapshot = nil
                }
            }
            .font(MonoFont.mono(MonoTypeSize.label2))
            .foregroundStyle(MonoColor.onPrimary)
            .padding(.horizontal, MonoSpacing.s12)
            .padding(.vertical, MonoSpacing.s8)
            .background(MonoColor.primary)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    /// A saved "in progress" workout that's already in history is a leftover from the 17 Dec bug: clear it.
    private func refreshPendingSnapshot() {
        let snapshot = ActiveSessionStore.shared.load()
        if let snapshot, let context = profile.modelContext,
           WorkoutFinisher.isAlreadyLogged(startedAt: snapshot.startedAt, in: context) {
            ActiveSessionStore.shared.clear()
            WorkoutLiveActivityManager.end()
            pendingSnapshot = nil
            return
        }
        pendingSnapshot = snapshot
    }
}

/// Placeholder for features that land in later milestones, so nothing is a dead end.
struct ComingCard: View {
    let title: String
    let detail: String
    let milestone: String
    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            HStack {
                MonoLabel(text: title, color: MonoColor.textPrimary)
                Spacer()
                MonoLabel(text: milestone, color: MonoColor.primary)
            }
            Text(detail).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .monoCard()
    }
}
