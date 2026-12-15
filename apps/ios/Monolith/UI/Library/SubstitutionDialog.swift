import SwiftUI

/// R4-1 / D-37: when an alternative is started and today's program session hasn't been done,
/// ask every time: Replace & push, Replace & skip, or Do it as an extra.
struct SubstitutionDialog: ViewModifier {
    @Binding var pending: LibraryCatalog.ProtocolItem?
    let plannedLabel: String
    let trainedToday: Bool
    let onChoose: (LibraryCatalog.ProtocolItem, ScheduleShift.Choice) -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(
            "Today's plan is \(plannedLabel). What should happen to it?",
            isPresented: Binding(get: { pending != nil && !trainedToday }, set: { if !$0 { pending = nil } }),
            titleVisibility: .visible,
            presenting: pending
        ) { item in
            Button("Replace & push \(plannedLabel) to next session") { onChoose(item, .replaceAndPush) }
            Button("Replace & skip \(plannedLabel) this week") { onChoose(item, .replaceAndSkip) }
            Button("Do it as an extra") { onChoose(item, .extra) }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: { _ in
            Text("Push keeps your progression intact. Skip moves on to your next session.")
        }
    }
}
