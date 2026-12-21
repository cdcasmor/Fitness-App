import DesignSystem
import SwiftUI

/// R4-2 / D-38: the Library "+" — change the program or add a second plan (Premium).
struct LibraryFab: View {
    let onChange: () -> Void
    let onSecondPlan: () -> Void

    var body: some View {
        Menu {
            Button(action: onChange) { Label("Change my program", systemImage: "arrow.triangle.2.circlepath") }
            Button(action: onSecondPlan) { Label("Add a second plan (Premium)", systemImage: "plus.square.on.square") }.disabled(!SecondPlan.premiumEnabled)
        } label: {
            MonoFabLabel()
        }
        .padding(MonoSpacing.s16)
        .accessibilityLabel("Change program or add a plan")
    }
}
