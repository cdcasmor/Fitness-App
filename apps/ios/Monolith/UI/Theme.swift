import DesignSystem
import SwiftUI

/// Typography + reusable pieces built only from design tokens (never hard-coded values).
enum MonoFont {
    static func display(_ size: CGFloat) -> Font {
        .custom(MonoFontFamily.display, size: size).weight(.bold).italic()
    }
    static func body(_ size: CGFloat = MonoTypeSize.body) -> Font { .custom(MonoFontFamily.body, size: size) }
    static func mono(_ size: CGFloat = MonoTypeSize.label1) -> Font { .custom(MonoFontFamily.mono, size: size) }
}

struct MonoLabel: View {
    let text: String
    var color: Color = MonoColor.secondary
    var body: some View {
        Text(text.uppercased()).font(MonoFont.mono()).foregroundStyle(color).tracking(1)
    }
}

struct MonoHeading: View {
    let text: String
    var size: CGFloat = MonoTypeSize.display3
    var body: some View {
        Text(text.uppercased()).font(MonoFont.display(size)).foregroundStyle(MonoColor.textPrimary)
    }
}

struct PrimaryButton: View {
    let title: String
    var enabled = true
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(MonoFont.display(MonoTypeSize.title))
                .frame(maxWidth: .infinity, minHeight: 52)
                .foregroundStyle(MonoColor.onPrimary)
                .background(enabled ? MonoColor.primary : MonoColor.surfaceHighest)
        }
        .disabled(!enabled)
    }
}

struct SecondaryButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(MonoFont.mono(MonoTypeSize.label1))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(MonoColor.textPrimary)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        }
    }
}

/// Selectable tile used by onboarding and check-ins.
struct ChoiceTile: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MonoFont.mono(MonoTypeSize.label1))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.horizontal, MonoSpacing.s8)
                .foregroundStyle(selected ? MonoColor.primary : MonoColor.textPrimary)
                .background(selected ? MonoColor.surfaceHigh : MonoColor.surfaceLow)
                .overlay(Rectangle().stroke(selected ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
        }
    }
}

extension View {
    func monoScreen() -> some View {
        background(MonoColor.bgBase.ignoresSafeArea()).preferredColorScheme(.dark)
    }

    func monoCard() -> some View {
        padding(MonoSpacing.s16)
            .background(MonoColor.surface)
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }
}

enum Format {
    static func kg(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}
