import DesignSystem
import SwiftUI

/// Menu items shown in the F5 app menu sheet (`≡` button).
enum AppMenuItem: String, CaseIterable, Identifiable, Sendable {
    case settings = "Settings"
    case profile = "Profile"
    case help = "Help"
    case signOut = "Sign out"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .settings: "slider.horizontal.3"
        case .profile: "person.crop.square"
        case .help: "questionmark.circle"
        case .signOut: "rectangle.portrait.and.arrow.right"
        }
    }

    var subtitle: String {
        switch self {
        case .settings: "Units, time zone, check-ins, and data"
        case .profile: "Name, biometrics, and training preferences"
        case .help: "How progression, check-ins, and swaps work"
        case .signOut: "Available once accounts launch"
        }
    }

    var isEnabled: Bool { self != .signOut }
}

/// F5: App menu sheet opened from the `≡` button across tabs (Settings, Profile, Help, Sign out).
struct AppMenuSheet: View {
    @Bindable var profile: Profile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                HStack {
                    Text("MONOLITH")
                        .font(MonoFont.display(MonoTypeSize.headline2))
                        .foregroundStyle(MonoColor.primary)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: MonoTypeSize.body, weight: .semibold))
                            .foregroundStyle(MonoColor.secondary)
                            .frame(width: 36, height: 36)
                            .background(MonoColor.surfaceContainer)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close menu")
                }

                VStack(spacing: MonoSpacing.s8) {
                    NavigationLink {
                        ProfileView(profile: profile)
                    } label: {
                        menuRow(.settings)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        EditProfileView(profile: profile)
                    } label: {
                        menuRow(.profile)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        AppHelpView()
                    } label: {
                        menuRow(.help)
                    }
                    .buttonStyle(.plain)

                    menuRow(.signOut)
                        .opacity(0.45)
                        .accessibilityHint("Disabled until accounts are available")
                }

                Spacer()
            }
            .padding(MonoSpacing.s24)
            .monoScreen()
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(MonoColor.primary)
    }

    private func menuRow(_ item: AppMenuItem) -> some View {
        HStack(spacing: MonoSpacing.s12) {
            Image(systemName: item.icon)
                .font(.system(size: MonoTypeSize.title, weight: .medium))
                .foregroundStyle(item.isEnabled ? MonoColor.primary : MonoColor.secondary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(item.rawValue)
                    .font(MonoFont.body())
                    .foregroundStyle(item.isEnabled ? MonoColor.textPrimary : MonoColor.secondary)
                Text(item.subtitle)
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            if item.isEnabled {
                Image(systemName: "chevron.right")
                    .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer)
    }
}

/// Plain-language help screen reachable from the App Menu.
struct AppHelpView: View {
    private let topics: [(title: String, detail: String)] = [
        ("Automatic load progression",
         "Log your sets and RPE during each session. When you hit the top of the rep range cleanly, your next target increases automatically by your experience step."),
        ("Pre- and post-workout check-ins",
         "Quick soreness, difficulty, and joint-pain ratings fine-tune your weekly set count between 2 and 5 sets per exercise."),
        ("Swapping exercises",
         "Tap Swap during a workout to pick a same-pattern alternative for the equipment you own, with an estimated starting weight."),
        ("Privacy and local storage",
         "Your profile, workouts, and nutrition logs stay stored privately on this device."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoHeading(text: "Help", size: MonoTypeSize.display2)
                ForEach(topics, id: \.title) { topic in
                    VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                        Text(topic.title)
                            .font(MonoFont.body())
                            .foregroundStyle(MonoColor.primary)
                        Text(topic.detail)
                            .font(MonoFont.body(MonoTypeSize.label1))
                            .foregroundStyle(MonoColor.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MonoSpacing.s16)
                    .background(MonoColor.surfaceContainer)
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}
