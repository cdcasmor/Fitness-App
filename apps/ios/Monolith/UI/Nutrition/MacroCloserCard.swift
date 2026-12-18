import DesignSystem
import SwiftUI

/// "Close your macros": a few of your own foods that fill tonight's protein gap. Tap + to log one.
struct MacroCloserCard: View {
    let proteinLeftG: Double
    let kcalLeft: Int
    let suggestions: [MacroCloser.Suggestion]
    let onLog: (MacroCloser.Suggestion) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                MonoLabel(text: "Close your macros", color: MonoColor.primary)
                Text("\(Int(proteinLeftG.rounded())) g protein left · \(max(kcalLeft, 0)) kcal left")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            }
            ForEach(suggestions) { s in
                HStack(spacing: MonoSpacing.s12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.item.name).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                            .lineLimit(1)
                        Text("\(servingText(s)) · +\(Int(s.proteinG)) g protein · \(s.kcal) kcal")
                            .font(MonoFont.mono(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                    }
                    Spacer()
                    Button { onLog(s) } label: {
                        Image(systemName: "plus").font(.system(size: MonoTypeSize.label1, weight: .bold))
                            .foregroundStyle(MonoColor.onPrimary)
                            .frame(width: 36, height: 36).background(MonoColor.primary, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Log \(servingText(s)) of \(s.item.name)")
                }
            }
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .monoGlassTile()
    }

    private func servingText(_ s: MacroCloser.Suggestion) -> String {
        let n = s.servings == s.servings.rounded() ? "\(Int(s.servings))" : String(format: "%.1f", s.servings)
        let label = s.item.servingLabel == "Last logged" ? "serving" : s.item.servingLabel.lowercased()
        return "\(n) × \(label)"
    }
}
