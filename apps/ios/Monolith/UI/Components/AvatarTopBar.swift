import DesignSystem
import SwiftUI

/// U9: replaces the repeated MONOLITH wordmark + ≡ bar on every tab.
/// The page's own large title carries the context; the avatar (top-right) opens the app menu.
struct AvatarTopBar: View {
    let initials: String
    let onTap: () -> Void

    var body: some View {
        HStack {
            Spacer()
            Button(action: onTap) {
                Text(initials)
                    .font(MonoFont.display(MonoTypeSize.title))
                    .foregroundStyle(MonoColor.onPrimary)
                    .frame(width: 40, height: 40)
                    .background(MonoColor.primary, in: Circle())
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Account and settings menu")
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s4)
        .background(MonoColor.bgBase.opacity(0.92))
    }
}

/// U9: slim row shown instead of the empty readiness dial until Apple Health is connected.
struct ConnectHealthRow: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: MonoSpacing.s12) {
                Image(systemName: "heart.text.square").foregroundStyle(MonoColor.primary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Connect Apple Health").font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                    Text("Unlock your daily readiness score").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(MonoColor.secondary)
            }
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
