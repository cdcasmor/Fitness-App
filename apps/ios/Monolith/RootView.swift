import SwiftData
import SwiftUI

/// Routes to onboarding until a profile exists, then to the tabbed app.
struct RootView: View {
    @Query private var profiles: [Profile]

    var body: some View {
        if let profile = profiles.first {
            MainTabView(profile: profile)
        } else {
            OnboardingView()
        }
    }
}
