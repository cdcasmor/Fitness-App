import DesignSystem
import SwiftUI

/// One option in a quick-action menu.
struct QuickAction: Identifiable {
    let id: String
    let title: String
    let systemImage: String
    var subtitle: String? = nil
    /// Small dot on the icon, e.g. "progress photos due this week".
    var badge = false
    var isEnabled = true
    let perform: () -> Void
}

/// Every "+" in the app (owner, 22 Dec): tap to blur the screen and stack labelled options next to the button.
/// Tap outside or the × to close. The chosen action runs after the menu has gone, so it can present its own sheet.
struct QuickActionButton<Label: View>: View {
    let actions: [QuickAction]
    let accessibilityLabel: String
    @ViewBuilder let label: () -> Label
    @State private var open = false
    @State private var anchor: CGRect = .zero
    @State private var pending: QuickAction?

    var body: some View {
        Button { present(true) } label: { label() }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilityLabel)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { anchor = $0 }
            .fullScreenCover(isPresented: $open, onDismiss: runPending) {
                QuickActionOverlay(actions: actions, anchor: anchor) { chosen in
                    pending = chosen
                    present(false)
                }
                .presentationBackground(.clear)
            }
    }

    /// The cover appears and leaves without the system slide; the overlay animates itself.
    private func present(_ show: Bool) {
        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) { open = show }
    }

    private func runPending() {
        guard let action = pending else { return }
        pending = nil
        action.perform()
    }
}
