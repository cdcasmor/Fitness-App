import DesignSystem
import SwiftUI

/// Formatting helpers for Profile / Settings rows (`settings/screen.png`, P1–P3).
enum ProfileFormatting {
    static func experienceShort(_ exp: Experience) -> String {
        switch exp {
        case .beginner: "BEGINNER"
        case .intermediate: "INTERMEDIATE"
        case .advanced: "ADVANCED"
        }
    }

    static func equipmentSummary(_ count: Int) -> String {
        count == 1 ? "1 ITEM" : "\(max(0, count)) ITEMS"
    }

    static func dobFieldLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date).uppercased()
    }
}

/// G4 / P1: Stitch Settings top bar (`SYSTEM // SETTINGS` + `MONOLITH`).
struct SettingsTopBar: View {
    var body: some View {
        HStack {
            Text("Settings")
                .font(MonoFont.label(MonoTypeSize.title))
                .foregroundStyle(MonoColor.textPrimary)
            Spacer()
            Text("MONOLITH")
                .font(MonoFont.mono(MonoTypeSize.label3))
                .tracking(1.5)
                .foregroundStyle(MonoColor.secondary)
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s12)
        .background(MonoColor.bgBase)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MonoColor.outlineGhost).frame(height: 1)
        }
    }
}

/// T1: Native iOS SwiftUI `Toggle` (standard Apple switch) tinted with `MonoColor.primary`.
struct SettingsToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Text(title)
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
                .multilineTextAlignment(.leading)
        }
        .toggleStyle(.switch)
        .tint(MonoColor.primary)
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s12)
    }
}

/// P1/U0: KG / LB now uses the native segmented control.
struct SettingsUnitsBar: View {
    @Binding var units: Units
    var body: some View { MonoUnitsPicker(units: $units) }
}

/// P1: Grouped bordered container matching Stitch `settings/screen.png`.
struct SettingsSectionBox<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            Text(title)
                .font(MonoFont.mono(MonoTypeSize.label2))
                .tracking(1.4)
                .foregroundStyle(MonoColor.secondary)
            VStack(spacing: 0) { content }
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
    }
}

/// P1: Standard row inside a `SettingsSectionBox` with optional right value and chevron.
struct SettingsRowLabel: View {
    let title: String
    var value: String? = nil
    var valueColor: Color = MonoColor.secondary
    var showChevron = true

    var body: some View {
        HStack(spacing: MonoSpacing.s8) {
            Text(title)
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
            Spacer()
            if let value {
                Text(value)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(valueColor)
            }
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s12)
        .contentShape(Rectangle())
    }
}

/// 1 px hairline divider inside a `SettingsSectionBox`.
struct SettingsRowDivider: View {
    var body: some View {
        Rectangle().fill(MonoColor.outlineGhost.opacity(0.6)).frame(height: 1)
    }
}

enum SettingsInfoModal: String, Identifiable {
    case appleHealth, subscription, exportData
    var id: String { rawValue }
    var tag: String {
        switch self {
        case .appleHealth: "Apple Health"
        case .subscription: "Subscription"
        case .exportData: "Data export"
        }
    }
    var title: String {
        switch self {
        case .appleHealth: "Apple Health"
        case .subscription: "MONOLITH PRO"
        case .exportData: "Export My Data"
        }
    }
    var detail: String {
        switch self {
        case .appleHealth: "HRV, sleep, resting heart rate, and workout history will connect via Apple Health in an upcoming update."
        case .subscription: "Sign in with Apple, cloud backup, and subscription management are coming soon."
        case .exportData: "Full JSON and CSV export of your workouts, targets, and food logs is coming soon."
        }
    }
}
