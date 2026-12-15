import DesignSystem
import SwiftUI
import UIKit

/// U0: native iOS segmented control tinted with the lime accent (replaces full-lime blocks).
enum MonoSegmentedAppearance {
    @MainActor static func apply() {
        let seg = UISegmentedControl.appearance()
        seg.selectedSegmentTintColor = UIColor(MonoColor.primary)
        seg.backgroundColor = UIColor(MonoColor.surfaceHigh)
        seg.setTitleTextAttributes([.foregroundColor: UIColor.black], for: .selected)
        seg.setTitleTextAttributes([.foregroundColor: UIColor(MonoColor.secondary)], for: .normal)
    }
}

/// Native KG / LB segmented control used in Settings and the app menu.
struct MonoUnitsPicker: View {
    @Binding var units: Units

    var body: some View {
        Picker("Units", selection: $units) {
            Text("KG").tag(Units.metric)
            Text("LB").tag(Units.imperial)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Weight units")
    }
}
