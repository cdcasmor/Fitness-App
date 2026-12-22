import DesignSystem
import SwiftUI

/// R4-2 / D-38: the Library "+" — change the program or add a second plan (Premium). Same menu as every "+".
struct LibraryFab: View {
    let onChange: () -> Void
    let onSecondPlan: () -> Void

    var body: some View {
        QuickActionButton(actions: [
            QuickAction(id: "train-change", title: "Change my program", systemImage: "arrow.triangle.2.circlepath",
                        perform: onChange),
            QuickAction(id: "train-second", title: "Add a second plan", systemImage: "plus.square.on.square",
                        subtitle: SecondPlan.premiumEnabled ? nil : "Premium", isEnabled: SecondPlan.premiumEnabled,
                        perform: onSecondPlan),
        ], accessibilityLabel: "Change program or add a plan") {
            MonoFabLabel()
        }
        .padding(MonoSpacing.s16)
    }
}
