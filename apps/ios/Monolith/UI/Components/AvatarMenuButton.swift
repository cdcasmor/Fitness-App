import DesignSystem
import SwiftUI

/// Top-right avatar on every tab: opens the app menu (profile, settings, privacy, help, sign out).
/// Replaces the Profile tab (4-tab navigation, approved 18 Dec).
struct AvatarMenuButton: View {
    @Bindable var profile: Profile
    @State private var showMenu = false

    private var initial: String {
        profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0).uppercased() } ?? "M"
    }

    var body: some View {
        Button { showMenu = true } label: {
            Text(initial)
                .font(MonoFont.label(MonoTypeSize.body))
                .foregroundStyle(MonoColor.onPrimary)
                .frame(width: 40, height: 40)
                .background(MonoColor.primary, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Profile and settings")
        .sheet(isPresented: $showMenu) {
            AppMenuSheet(profile: profile).presentationDetents([.medium, .large])
        }
    }
}

/// Screen title row shared by the four tabs: small label, big heading, avatar on the right.
struct TabHeader: View {
    let label: String
    let title: String
    @Bindable var profile: Profile

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                MonoLabel(text: label, color: MonoColor.primary)
                MonoHeading(text: title, size: MonoTypeSize.display2)
            }
            Spacer()
            AvatarMenuButton(profile: profile)
        }
    }
}
