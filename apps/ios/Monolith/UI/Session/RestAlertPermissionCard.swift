import DesignSystem
import SwiftUI
import UIKit
import UserNotifications

/// Asks for notification permission at a calm moment, at the top of the workout, instead of mid-set
/// (tester feedback, 17 Dec: "it didn't prompt me to enable notifications").
/// Not decided yet → "Turn on" card. Denied → a small Settings link. Allowed or dismissed → nothing.
struct RestAlertPermissionCard: View {
    @State private var status: UNAuthorizationStatus?
    @AppStorage("monolith.restAlertCardDismissed") private var dismissed = false

    var body: some View {
        Group {
            switch status {
            case .notDetermined?:
                card(title: "Get a buzz when rest is over",
                     detail: "Monolith tells you when your rest ends and which set is next, even with your phone locked.",
                     action: "Turn on") { Task { await request() } }
            case .denied? where !dismissed:
                card(title: "Rest alerts are off",
                     detail: "Turn on notifications for Monolith in Settings to hear when rest ends.",
                     action: "Open Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            default:
                EmptyView()
            }
        }
        .task { await refresh() }
    }

    private func card(title: String, detail: String, action: String, onTap: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack(alignment: .top) {
                Label(title, systemImage: "bell.badge")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
                Spacer()
                Button { dismissed = true; status = nil } label: {
                    Image(systemName: "xmark").foregroundStyle(MonoColor.secondary)
                }
                .accessibilityLabel("Not now")
            }
            Text(detail)
                .font(MonoFont.body(MonoTypeSize.label2))
                .foregroundStyle(MonoColor.secondary)
            Button(action: onTap) {
                Text(action.uppercased())
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.onPrimary)
                    .padding(.horizontal, MonoSpacing.s12)
                    .padding(.vertical, MonoSpacing.s8)
                    .background(MonoColor.primary, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(MonoSpacing.s12)
        .monoGlassTile()
    }

    private func refresh() async {
        let current = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        status = (current == .notDetermined && dismissed) ? nil : current
    }

    private func request() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        await refresh()
    }
}
