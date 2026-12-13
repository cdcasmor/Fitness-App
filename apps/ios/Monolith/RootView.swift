import SwiftData
import SwiftUI

/// Routes to Welcome auth -> Onboarding -> MainTabView, syncing accounts & offline NSOD queue on launch (C1/C4).
struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [Profile]
    @State private var auth = AuthManager.shared

    var body: some View {
        if let profile = profiles.first {
            MainTabView(profile: profile)
                .task {
                    await ProgramStore.onLaunch(in: context, profile: profile)
                    await auth.syncNow(in: context)
                }
        } else if auth.isSignedIn || auth.skippedAuthForLocalMode {
            OnboardingView()
        } else {
            AuthWelcomeView()
        }
    }
}
