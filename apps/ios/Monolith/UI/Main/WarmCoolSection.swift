import DesignSystem
import SwiftUI

/// C1: warm-up / cool-down card shown around the workout blocks.
struct WarmCoolSection: View {
    let title: String
    let minutes: Int
    let lines: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                MonoLabel(text: title, color: MonoColor.primary)
                Spacer()
                MonoLabel(text: "\(minutes) MIN", color: MonoColor.secondary)
            }
            ForEach(lines, id: \.self) { line in
                Text("▸ \(line)").font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }
}
