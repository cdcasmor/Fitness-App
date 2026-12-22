import Foundation
import Testing
@testable import Monolith

@Suite("Workout rhythm: lifting share vs plan, rest summary (22 Dec)")
struct SessionRhythmTests {
    private func sets(_ n: Int, reps: Int, block: Int) -> [SessionRhythm.SetInfo] {
        Array(repeating: .init(reps: reps, block: block), count: n)
    }

    @Test func setTimeHasAFloor() {
        #expect(SessionRhythm.setSeconds(reps: 3) == 20)
        #expect(SessionRhythm.setSeconds(reps: 10) == 40)
    }

    @Test func heavyPlanHasASmallLiftingShare() {
        // 3 heavy sets of 5 (20 s each) with 2 × 180 s rest: 60 / 420 ≈ 14 %.
        let share = SessionRhythm.planShare(sets(3, reps: 5, block: 1))
        #expect(abs(share - 60.0 / 420.0) < 0.001)
    }

    @Test func reportAveragesRestOverRestsTaken() {
        let done = sets(4, reps: 10, block: 2)
        let r = SessionRhythm.report(done: done, planned: done, elapsed: 600, totalRest: 300, longestRest: 120)
        #expect(r.averageRestSeconds == 100)      // 300 s over 3 rests
        #expect(r.plannedRestSeconds == 75)       // accessory block
        #expect(r.longGapSeconds == nil)
        #expect(abs(r.liftingShare - 160.0 / 600.0) < 0.001)
        #expect(r.restVerdict == "Rests matched the plan.")
    }

    @Test func longGapsAndShortRestsAreFlagged() {
        let done = sets(3, reps: 5, block: 1)
        let r = SessionRhythm.report(done: done, planned: done, elapsed: 1800, totalRest: 200, longestRest: 9 * 60)
        #expect(r.longGapSeconds == 540)
        #expect(r.restVerdict?.hasPrefix("Rests were shorter") == true)
    }
}
