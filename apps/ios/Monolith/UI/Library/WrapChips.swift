import DesignSystem
import SwiftUI

/// U10: suggestion chips that wrap onto new lines instead of truncating.
struct WrapChips: View {
    let items: [String]
    var selected: String = ""
    let onTap: (String) -> Void

    var body: some View {
        FlowLayout(spacing: MonoSpacing.s8) {
            ForEach(items, id: \.self) { chip in
                Button { onTap(chip) } label: {
                    Text(chip)
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(chip == selected ? MonoColor.onPrimary : MonoColor.textPrimary)
                        .padding(.horizontal, MonoSpacing.s12)
                        .padding(.vertical, MonoSpacing.s8)
                        .background(chip == selected ? MonoColor.primary : MonoColor.surfaceLow, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Minimal flow layout (left-aligned rows that wrap).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
