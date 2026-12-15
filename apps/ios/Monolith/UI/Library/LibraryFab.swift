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
            Image(systemName: "plus")
                .font(.system(size: MonoTypeSize.headline1, weight: .bold))
                .foregroundStyle(MonoColor.onPrimary)
                .frame(width: 56, height: 56)
                .background(MonoColor.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
        }
        .padding(MonoSpacing.s16)
        .accessibilityLabel("Change program or add a plan")
    }
}
