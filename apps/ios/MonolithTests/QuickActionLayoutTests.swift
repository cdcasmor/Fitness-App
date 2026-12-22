import CoreGraphics
import Testing
@testable import Monolith

@Suite("Quick-action menu placement (22 Dec)")
struct QuickActionLayoutTests {
    private let screen = CGSize(width: 393, height: 852)

    @Test func bottomRightFabStacksAbove() {
        let fab = CGRect(x: 321, y: 680, width: 56, height: 56)
        let p = QuickActionLayout.place(anchor: fab, in: screen, rowsHeight: 260)
        #expect(p.above)
        #expect(p.trailing == CGFloat(16))
        #expect(p.edge == CGFloat(852 - 680 + 12))
        #expect(p.close == CGPoint(x: 349, y: 708))
    }

    @Test func zeroFrameFallsBackToBottomRight() {
        let p = QuickActionLayout.place(anchor: .zero, in: screen, rowsHeight: 200)
        #expect(p.above)
        #expect(p.trailing == CGFloat(16))
        #expect(p.close.x > 300 && p.close.y > 600)
    }

    @Test func cardButtonNearTopStacksBelow() {
        let cam = CGRect(x: 333, y: 200, width: 44, height: 44)
        let p = QuickActionLayout.place(anchor: cam, in: screen, rowsHeight: 220)
        #expect(!p.above)
        #expect(p.edge == CGFloat(256))
    }

    @Test func lowButtonWithoutRoomBelowStillStacksAbove() {
        let cam = CGRect(x: 333, y: 760, width: 44, height: 44)
        let p = QuickActionLayout.place(anchor: cam, in: screen, rowsHeight: 220)
        #expect(p.above)
    }

    @Test func offScreenFrameIsIgnored() {
        let p = QuickActionLayout.place(anchor: CGRect(x: 333, y: 1400, width: 44, height: 44), in: screen, rowsHeight: 220)
        #expect(p.close.y < screen.height)
    }
}
