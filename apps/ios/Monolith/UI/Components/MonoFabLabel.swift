import DesignSystem
import SwiftUI

/// The square "+" look used by every quick-action button (Train, Fuel, Progress, Today's body card).
/// `size` 44 fits inside a card corner; the glyph can be swapped (camera on the body card).
struct MonoFabLabel: View {
    var systemImage = "plus"
    var size: CGFloat = 56

    /// Bottom padding for a scrolling screen with a floating + (56 pt button + 16 pt margin + breathing room),
    /// so the last card can scroll clear of the button.
    static let scrollClearance: CGFloat = MonoSpacing.s48 + MonoSpacing.s48

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.43, weight: .bold))
            .foregroundStyle(MonoColor.onPrimary)
            .frame(width: size, height: size)
            .background(MonoColor.primary, in: RoundedRectangle(cornerRadius: size * 0.29, style: .continuous))
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
    }
}
