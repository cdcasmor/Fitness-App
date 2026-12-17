import DesignSystem
import SwiftUI

/// One macro bar (label, "current / target", traffic-light fill). Shared by the dashboard and Nutrition.
struct MacroBarRow: View {
    let bar: NutritionDays.MacroBar
    var height: CGFloat = 8

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            HStack(spacing: MonoSpacing.s8) {
                Text(bar.label)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .tracking(1)
                    .foregroundStyle(MonoColor.textPrimary)
                Spacer()
                if bar.status != .none {
                    Text(bar.status.label.uppercased())
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(bar.status.color)
                }
                Text(bar.readout)
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(bar.current > 0 ? MonoColor.textPrimary : MonoColor.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(MonoColor.surfaceHighest)
                    Capsule()
                        .fill(bar.status.color)
                        .frame(width: geo.size.width * bar.progress)
                }
            }
            .frame(height: height)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(bar.label) \(bar.readout) \(bar.status.label)")
    }
}

extension MacroStatus {
    var color: Color {
        switch self {
        case .none: MonoColor.secondary
        case .low: MonoColor.statusLow
        case .good: MonoColor.statusGood
        case .over: MonoColor.statusOver
        }
    }
}
