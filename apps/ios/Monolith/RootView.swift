import DesignSystem
import SwiftUI

/// M0 placeholder: proves the app builds, signs and runs on a device with the design tokens.
/// Real onboarding (F-01) replaces this in M2.
struct RootView: View {
    var body: some View {
        ZStack {
            MonoColor.bgBase.ignoresSafeArea()
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                Text("MONOLITH")
                    .font(.custom(MonoFontFamily.display, size: MonoTypeSize.display1))
                    .foregroundStyle(MonoColor.primary)
                Text(AppInfo.buildLabel)
                    .font(.custom(MonoFontFamily.mono, size: MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
            .padding(MonoSpacing.s24)
        }
    }
}

#Preview {
    RootView()
}
