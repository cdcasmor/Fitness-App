import DesignSystem
import SwiftData
import SwiftUI

/// Menu items shown in the polished F5 app menu sheet (`≡` button).
enum AppMenuItem: String, CaseIterable, Identifiable, Sendable {
    case profile = "Profile"
    case settings = "Settings"
    case units = "Units"
    case privacy = "Privacy"
    case help = "Help"
    case logOut = "Log out"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .profile: "person.crop.square"
        case .settings: "slider.horizontal.3"
        case .units: "scalemass"
        case .privacy: "lock.shield"
        case .help: "questionmark.circle"
        case .logOut: "rectangle.portrait.and.arrow.right"
        }
    }

    var subtitle: String {
        switch self {
        case .profile: "Name, biometrics, and training preferences"
        case .settings: "Time zone, check-ins, health, and data"
        case .units: "Switch between kilograms (KG) and pounds (LB)"
        case .privacy: "Encrypted private photos and on-device control"
        case .help: "How progression, check-ins, and swaps work"
        case .logOut: "Sign out and clear local session data"
        }
    }

    var isDestructive: Bool { self == .logOut }
}

/// F5: Polished app menu sheet (`≡`) with Profile, Settings, Units, Privacy, Help, and Log out with confirmation.
struct AppMenuSheet: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmLogOut = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    header
                    VStack(spacing: MonoSpacing.s8) {
                        NavigationLink { EditProfileView(profile: profile) } label: { menuRow(.profile) }
                            .buttonStyle(.plain)
                        NavigationLink { ProfileView(profile: profile) } label: { menuRow(.settings) }
                            .buttonStyle(.plain)
                        unitsRow
                        NavigationLink { AppPrivacyView() } label: { menuRow(.privacy) }
                            .buttonStyle(.plain)
                        NavigationLink { AppHelpView() } label: { menuRow(.help) }
                            .buttonStyle(.plain)
                        Button { confirmLogOut = true } label: { menuRow(.logOut) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(MonoSpacing.s24)
            }
            .monoScreen()
            .toolbar(.hidden, for: .navigationBar)
            .confirmationDialog(
                "Log out and clear your local profile and session cache on this device?",
                isPresented: $confirmLogOut,
                titleVisibility: .visible
            ) {
                Button("Log out", role: .destructive) { logOut() }
            }
        }
        .tint(MonoColor.primary)
    }

    private var header: some View {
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
    }

    private var unitsRow: some View {
        HStack(spacing: MonoSpacing.s12) {
            Image(systemName: AppMenuItem.units.icon)
                .font(.system(size: MonoTypeSize.title, weight: .medium))
                .foregroundStyle(MonoColor.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(AppMenuItem.units.rawValue)
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.textPrimary)
                Text(AppMenuItem.units.subtitle)
                    .font(MonoFont.body(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            HStack(spacing: 0) {
                unitChip("KG", active: profile.units == .metric) { profile.units = .metric }
                unitChip("LB", active: profile.units == .imperial) { profile.units = .imperial }
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer)
    }

    private func unitChip(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .padding(.horizontal, MonoSpacing.s12)
                .padding(.vertical, MonoSpacing.s8)
                .background(active ? MonoColor.primary : MonoColor.surfaceLow)
        }
        .buttonStyle(.plain)
    }

    private func menuRow(_ item: AppMenuItem) -> some View {
        HStack(spacing: MonoSpacing.s12) {
            Image(systemName: item.icon)
                .font(.system(size: MonoTypeSize.title, weight: .medium))
                .foregroundStyle(item.isDestructive ? Color.red.opacity(0.85) : MonoColor.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(item.rawValue)
                    .font(MonoFont.body())
                    .foregroundStyle(item.isDestructive ? Color.red.opacity(0.85) : MonoColor.textPrimary)
                Text(item.subtitle)
                    .font(MonoFont.body(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            if !item.isDestructive {
                Image(systemName: "chevron.right")
                    .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer)
    }

    private func logOut() {
        try? context.delete(model: PlannedExercise.self)
        try? context.delete(model: WorkoutLog.self)
        try? context.delete(model: FoodEntry.self)
        try? context.delete(model: Profile.self)
        try? context.save()
        dismiss()
    }
}
