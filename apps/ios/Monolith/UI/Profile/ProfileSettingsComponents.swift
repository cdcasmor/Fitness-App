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
            Text("SYSTEM // SETTINGS")
                .font(MonoFont.mono(MonoTypeSize.label1))
                .tracking(1.2)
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

/// G6 / P1: Square 0 px radius Hyper-Lime toggle matching Stitch `settings/screen.png`.
struct SquareLimeToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(spacing: MonoSpacing.s12) {
                Text(title)
                    .font(MonoFont.body())
                    .foregroundStyle(MonoColor.textPrimary)
                    .multilineTextAlignment(.leading)
                Spacer()
                ZStack(alignment: isOn ? .trailing : .leading) {
                    Rectangle()
                        .fill(isOn ? MonoColor.primary : MonoColor.surfaceHighest)
                        .frame(width: 44, height: 24)
                        .overlay(Rectangle().stroke(isOn ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                    Rectangle()
                        .fill(isOn ? MonoColor.onPrimary : MonoColor.secondary)
                        .frame(width: 16, height: 16)
                        .padding(MonoSpacing.s4)
                }
            }
            .padding(.horizontal, MonoSpacing.s16)
            .padding(.vertical, MonoSpacing.s12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

/// P1: Full-width two-cell flat KG / LB segmented control.
struct SettingsUnitsBar: View {
    @Binding var units: Units

    var body: some View {
        HStack(spacing: 0) {
            cell("KG", active: units == .metric) { units = .metric }
            cell("LB", active: units == .imperial) { units = .imperial }
        }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func cell(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(MonoFont.mono(MonoTypeSize.label1))
                .tracking(1)
                .frame(maxWidth: .infinity, minHeight: 46)
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .background(active ? MonoColor.primary : MonoColor.surfaceLow)
        }
        .buttonStyle(.plain)
    }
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
                .background(MonoColor.surfaceLow)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
