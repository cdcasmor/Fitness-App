import Foundation
import Testing
@testable import Monolith

/// D-79: an old heart rate never looks live, and a watch that didn't start says so.
@Suite("Live heart rate and watch start")
struct LiveHeartRateTests {
    private let now = Date(timeIntervalSince1970: 1_798_000_000)
    private func reading(_ bpm: Double, ago: TimeInterval) -> HeartRateReading { .init(bpm: bpm, at: now.addingTimeInterval(-ago)) }

    @Test func freshIsLiveOldSaysHowOldAncientIsHidden() {
        #expect(LiveHeartRate.text(reading(129.4, ago: 5), now: now)?.text == "Heart rate 129 BPM")
        #expect(LiveHeartRate.text(reading(153, ago: 45), now: now)?.text == "153 BPM · 1 min ago")
        #expect(LiveHeartRate.text(reading(153, ago: 125), now: now)?.text == "153 BPM · 2 min ago")
        #expect(LiveHeartRate.text(reading(153, ago: 125), now: now)?.live == false)
        #expect(LiveHeartRate.text(reading(153, ago: 700), now: now) == nil)
        #expect(LiveHeartRate.text(nil, now: now) == nil)
    }

    @Test func theNewestReadingWinsWhateverItsSource() {
        let watch = reading(129, ago: 3), health = reading(153, ago: 120)
        #expect(LiveHeartRate.newest(watch, health) == watch)
        #expect(LiveHeartRate.newest(health, nil) == health)
        #expect(LiveHeartRate.newest(nil, nil) == nil)
    }

    private func problem(uses: Bool = true, paired: Bool = true, installed: Bool = true, ago: TimeInterval? = 60,
                         confirmed: Bool = false, error: String? = nil) -> WatchStart.Problem? {
        WatchStart.problem(usesWatch: uses, isPaired: paired, isInstalled: installed,
                           requestedAt: ago.map { now.addingTimeInterval(-$0) }, confirmed: confirmed, error: error, now: now)
    }

    @Test func aWatchThatDidNotStartIsReported() {
        #expect(problem() == .noAnswer)
        #expect(problem(ago: 5) == nil) // still opening
        #expect(problem(installed: false, ago: 5) == .notInstalled)
        #expect(problem(ago: 5, error: "Not allowed.") == .failed("Not allowed."))
    }

    @Test func nothingIsSaidWhenItIsFineOrThereIsNoWatch() {
        #expect(problem(confirmed: true, error: "old") == nil)
        #expect(problem(uses: false) == nil)
        #expect(problem(paired: false) == nil)
        #expect(problem(ago: nil) == nil)
    }
}
