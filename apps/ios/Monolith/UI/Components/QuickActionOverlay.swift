import DesignSystem
import SwiftUI

/// The open state of a `QuickActionButton`: blurred, dimmed screen; options stacked beside the button
/// (above it when the button is in the lower half of the screen, below it otherwise); × where the button was.
struct QuickActionOverlay: View {
    let actions: [QuickAction]
    /// The button's frame in global (screen) coordinates.
    let anchor: CGRect
    /// nil = closed without choosing.
    let onSelect: (QuickAction?) -> Void
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let origin = geo.frame(in: .global).origin
            let local = anchor.offsetBy(dx: -origin.x, dy: -origin.y)
            let place = QuickActionLayout.place(anchor: local, in: geo.size, rowsHeight: CGFloat(actions.count) * 72)
            ZStack {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(MonoColor.bgBase.opacity(0.55))
                    .opacity(shown ? 1 : 0)
                    .onTapGesture { close(nil) }
                    .accessibilityHidden(true)

                VStack(alignment: .trailing, spacing: MonoSpacing.s12) {
                    ForEach(Array(actions.enumerated()), id: \.element.id) { index, action in
                        row(action)
                            .opacity(shown ? 1 : 0)
                            .offset(y: shown || reduceMotion ? 0 : (place.above ? 12 : -12))
                            .animation(reduceMotion ? .easeOut(duration: 0.15)
                                       : .spring(duration: 0.3).delay(Double(index) * 0.03), value: shown)
                    }
                }
                .frame(maxWidth: geo.size.width - 2 * MonoSpacing.s16, alignment: .trailing)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: place.above ? .bottomTrailing : .topTrailing)
                .padding(.trailing, place.trailing)
                .padding(place.above ? .bottom : .top, place.edge)

                Button { close(nil) } label: {
                    MonoFabLabel(systemImage: "xmark", size: anchor.width > 0 ? min(anchor.width, 56) : 56)
                        .rotationEffect(.degrees(shown || reduceMotion ? 0 : -90))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close menu")
                .position(place.close)
            }
        }
        .ignoresSafeArea()
        .accessibilityAction(.escape) { close(nil) }
        .onAppear { withAnimation(.easeOut(duration: 0.2)) { shown = true } }
    }

    private func row(_ action: QuickAction) -> some View {
        Button { close(action) } label: {
            HStack(spacing: MonoSpacing.s12) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(action.title)
                        .lineLimit(1)
                        .font(MonoFont.label(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.textPrimary)
                    if let subtitle = action.subtitle {
                        Text(subtitle)
                            .lineLimit(2)
                            .multilineTextAlignment(.trailing)
                            .font(MonoFont.body(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                }
                Image(systemName: action.systemImage)
                    .font(.system(size: MonoTypeSize.body, weight: .semibold))
                    .foregroundStyle(MonoColor.onPrimary)
                    .frame(width: 44, height: 44)
                    .background(MonoColor.primary, in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        if action.badge {
                            Circle().fill(MonoColor.statusLow).frame(width: 10, height: 10)
                                .overlay(Circle().stroke(MonoColor.bgBase, lineWidth: 2))
                                .offset(x: 3, y: -3)
                        }
                    }
            }
            .padding(.leading, MonoSpacing.s16)
            .padding(.trailing, MonoSpacing.s4)
            .padding(.vertical, MonoSpacing.s4)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            .opacity(action.isEnabled ? 1 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(!action.isEnabled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(action.title)
        .accessibilityHint(action.subtitle ?? "")
        .accessibilityValue(action.badge ? "Due" : "")
    }

    private func close(_ chosen: QuickAction?) {
        withAnimation(.easeIn(duration: 0.15)) { shown = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { onSelect(chosen) }
    }
}
