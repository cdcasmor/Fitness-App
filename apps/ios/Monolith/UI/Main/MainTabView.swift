import DesignSystem
import SwiftUI

/// Tab bar per design system: DASHBOARD · LIBRARY · NUTRITION · PROFILE.
struct MainTabView: View {
    @Bindable var profile: Profile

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
            Tab("DASHBOARD", systemImage: "square.grid.2x2") {
                NavigationStack { CommandCenterView(profile: profile) }
            }
            Tab("LIBRARY", systemImage: "books.vertical") {
                NavigationStack { LibraryView(profile: profile) }
            }
            Tab("NUTRITION", systemImage: "fork.knife") {
                NavigationStack { NutritionView(profile: profile) }
            }
            Tab("PROFILE", systemImage: "person.crop.square") {
                NavigationStack { ProfileView(profile: profile) }
            }
        }
        .tint(MonoColor.primary)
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
