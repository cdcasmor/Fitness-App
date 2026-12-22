import CoreGraphics

/// Where a quick-action menu's rows and × go for a button at `anchor` (both in the same screen coordinates).
/// Pure and clamped so the rows always stay on screen, even if the button's frame is stale or missing (22 Dec).
enum QuickActionLayout {
    struct Placement: Equatable {
        /// Rows stack above the button (button in the lower half) or below it.
        let above: Bool
        /// Distance from the screen's right edge to the rows' right edge.
        let trailing: CGFloat
        /// Distance from the bottom edge (above) or top edge (below) to the rows.
        let edge: CGFloat
        /// Where the × sits (the button's centre, kept on screen).
        let close: CGPoint
    }

    static func place(anchor: CGRect, in size: CGSize, rowsHeight: CGFloat, margin: CGFloat = 16,
                      gap: CGFloat = 12, safeTop: CGFloat = 59, safeBottom: CGFloat = 34) -> Placement {
        // No usable frame (zero, or off screen): treat it as the usual bottom-right floating button.
        let fallback = CGRect(x: size.width - margin - 56, y: size.height - safeBottom - 100, width: 56, height: 56)
        let usable = anchor.width > 0 && anchor.height > 0
            && anchor.minX >= 0 && anchor.maxX <= size.width && anchor.minY >= 0 && anchor.maxY <= size.height
        let a = usable ? anchor : fallback
        let roomAbove = a.minY - gap - safeTop
        let roomBelow = size.height - safeBottom - a.maxY - gap
        let above = a.midY > size.height / 2 ? roomAbove >= rowsHeight || roomAbove >= roomBelow
                                             : !(roomBelow >= rowsHeight || roomBelow >= roomAbove)
        let edge = above ? max(safeBottom, size.height - a.minY + gap) : max(safeTop, a.maxY + gap)
        return Placement(above: above, trailing: max(margin, size.width - a.maxX), edge: edge,
                         close: CGPoint(x: a.midX, y: a.midY))
    }
}
