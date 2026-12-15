import UIKit
import DesignSystem
import SwiftUI

/// Typography + reusable pieces built only from design tokens (never hard-coded values).
/// F2: Space Grotesk slanted is reserved for titles; body, labels, and numbers use Inter / SF Rounded.
enum MonoFont {
    static func display(_ size: CGFloat) -> Font { MonoFonts.displayFont(size: size) }
    static func body(_ size: CGFloat = MonoTypeSize.body) -> Font { .custom(MonoFontFamily.body, size: size) }
    static func label(_ size: CGFloat = MonoTypeSize.label1) -> Font { .custom("Inter-SemiBold", size: size) }
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func mono(_ size: CGFloat = MonoTypeSize.label1) -> Font { .custom("Inter-SemiBold", size: size) }
    static func tinyData(_ size: CGFloat = MonoTypeSize.label3) -> Font { .custom(MonoFontFamily.mono, size: size) }
}

struct MonoLabel: View {
    let text: String
    var color: Color = MonoColor.secondary
    var body: some View {
        Text(text).font(MonoFont.label()).foregroundStyle(color).tracking(0.3)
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
                .background(enabled ? MonoColor.primary : MonoColor.surfaceHighest, in: Capsule())
        }
        .disabled(!enabled)
    }
}

struct SecondaryButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(MonoFont.label(MonoTypeSize.body))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(MonoColor.textPrimary)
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
                .font(MonoFont.label(MonoTypeSize.label1))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.horizontal, MonoSpacing.s8)
                .foregroundStyle(selected ? MonoColor.primary : MonoColor.textPrimary)
                .background(selected ? MonoColor.surfaceHigh : MonoColor.surfaceLow,
                            in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous)
                    .stroke(selected ? MonoColor.primary : Color.clear, lineWidth: 1.5))
        }
    }
}

extension View {
    /// Every screen: dark background, drag-to-dismiss keyboard, and a "Done" key above any keyboard
    /// (number pads have no return key, so without it the keyboard could not be hidden).
    func monoScreen() -> some View {
        background(MonoColor.bgBase.ignoresSafeArea())
            .preferredColorScheme(.dark)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
                        .font(MonoFont.body(MonoTypeSize.label1).weight(.semibold))
                        .foregroundStyle(MonoColor.primary)
                }
            }
    }

    func monoCard() -> some View {
        padding(MonoSpacing.s16)
            .monoGlassTile()
    }

    /// LG1: iOS 26 Liquid Glass surface with `.ultraThinMaterial` fallback on iOS 18.
    @ViewBuilder
    func monoGlassTile(cornerRadius: CGFloat = MonoRadius.all) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            self
                .background(MonoColor.surfaceContainer.opacity(0.45), in: shape)
                .glassEffect(.regular, in: shape)
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .background(MonoColor.surfaceContainer.opacity(0.65), in: shape)
        }
    }
}

enum Format {
    static func kg(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}
