import DesignSystem
import SwiftUI

/// The floating "+" used on Train, Fuel and Progress (one look, one place to change it).
struct MonoFabLabel: View {
    var systemImage = "plus"

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: MonoTypeSize.headline1, weight: .bold))
            .foregroundStyle(MonoColor.onPrimary)
            .frame(width: 56, height: 56)
            .background(MonoColor.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
    }
}
