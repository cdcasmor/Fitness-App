import DesignSystem
import SwiftUI

/// L1: expandable row for endurance/quick protocols with a working Start button.
struct StandaloneProtocolRow: View {
    let item: LibraryCatalog.ProtocolItem
    @Binding var expandedId: String?
    let onStart: () -> Void

    var body: some View {
        let expanded = expandedId == item.id
        VStack(alignment: .leading, spacing: 0) {
            Button { expandedId = expanded ? nil : item.id } label: {
                ProtocolRowCard(item: item, isActiveToday: expanded)
            }
            .buttonStyle(.plain)
            if expanded {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    Text(item.overview).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                    ForEach(item.blocks, id: \.self) { block in
                        Text("▸ \(block)").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.textPrimary)
                    }
                    PrimaryButton(title: "Start session", action: onStart)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(MonoSpacing.s12).background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
        }
    }
}
