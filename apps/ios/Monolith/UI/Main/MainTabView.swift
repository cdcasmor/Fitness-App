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
        TabView {
            Tab("TODAY", systemImage: "sun.max") { stack { CommandCenterView(profile: profile) } }
            Tab("TRAIN", systemImage: "dumbbell") { stack { LibraryView(profile: profile) } }
            Tab("FUEL", systemImage: "fork.knife") { stack { NutritionView(profile: profile) } }
            Tab("PROGRESS", systemImage: "chart.line.uptrend.xyaxis") { stack { ProgressHubView(profile: profile) } }
        }
        .tint(MonoColor.primary)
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

    /// The unfinished-workout bar sits below the page, never over it. (A safe-area inset on the stack does not
    /// reach pushed screens, so their bottom buttons would still be covered.)
    private func stack<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) {
            NavigationStack { content() }
            if let snap = pendingSnapshot, resumedSession == nil {
                ResumeWorkoutBar(snapshot: snap, onDiscard: { confirmDiscardPending = true }, onResume: { resume(snap) })
            }
        }
        .background(MonoColor.bgBase)
    }

    private func resume(_ snapshot: ActiveSessionSnapshot) {
        if let model = ActiveSessionModel.restore(from: snapshot, planned: planned, fallbackUnits: profile.units) {
            resumedSession = model
            WatchWorkoutLauncher.start(.traditionalStrengthTraining) // a resumed workout continues on the watch
        } else {
            ActiveSessionStore.shared.clear()
            WorkoutLiveActivityManager.end()
            pendingSnapshot = nil
        }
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
