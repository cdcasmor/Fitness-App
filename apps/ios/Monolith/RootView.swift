import SwiftData
import SwiftUI

/// Routes to Welcome auth -> Onboarding -> MainTabView.
/// Restores Keychain session on launch and silently refreshes tokens on launch & foreground (U1).
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var profiles: [Profile]
    @State private var auth = AuthManager.shared
    @State private var termsAccepted = Terms.accepted || UITestSeed.isActive

    var body: some View {
        Group {
            if !termsAccepted {
                TermsView(requireAcceptance: true) { termsAccepted = true }
            } else if auth.requiresReauthentication || (auth.signedOutExplicitly && !auth.isSignedIn) {
                AuthWelcomeView()
            } else if let profile = profiles.first {
                MainTabView(profile: profile)
                    .task {
                        guard !UITestSeed.isActive else { return }
                        WatchSessionBridge.shared.activateIfNeeded() // link ready before the first workout
                        // An existing schedule is current straight away; the first one waits for restored history.
                        if ScheduleStore.shared.week(for: profile) != nil { ScheduleStore.shared.refresh(profile: profile, in: context) }
                        _ = await auth.restoreAndRefreshIfNeeded()
                        await ProgramStore.onLaunch(in: context, profile: profile)
                        await auth.syncNow(in: context)
                        ScheduleStore.shared.refresh(profile: profile, in: context)
                    }
            } else if auth.isSignedIn || auth.skippedAuthForLocalMode {
                OnboardingView()
                    .task { _ = await auth.restoreAndRefreshIfNeeded() }
            } else {
                AuthWelcomeView()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // A new day can mean a new week or a missed workout.
            if phase == .active, let profile = profiles.first, ScheduleStore.shared.week(for: profile) != nil {
                ScheduleStore.shared.refresh(profile: profile, in: context)
            }
            guard auth.isSignedIn, !UITestSeed.isActive else { return }
            if phase == .active {
                WorkoutLiveActivityManager.endIfOrphaned()
                Task { _ = await auth.restoreAndRefreshIfNeeded() }
            }
            // D-53: back up whenever the app goes to the background.
            if phase == .background { Task { await auth.syncNow(in: context) } }
        }
    }
}
