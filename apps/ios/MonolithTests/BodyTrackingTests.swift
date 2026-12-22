import Foundation
import Testing
@testable import Monolith

private let now = Date(timeIntervalSince1970: 1_800_000_000)
private func daysAgo(_ d: Double) -> Date { now.addingTimeInterval(-d * 86_400) }

/// 21 daily weigh-ins ending today, changing by `perWeek` kg per week from `start`.
private func series(start: Double, perWeek: Double) -> [(Date, Double)] {
    var out: [(Date, Double)] = []
    for i in 0...20 {
        let day: Double = Double(20 - i)
        let value: Double = start + Double(i) * perWeek / 7.0
        out.append((daysAgo(day), value))
    }
    return out
}

@Suite("D-55 Body tracking")
struct BodyTrackingTests {
    @Test func weeklyAveragesGroupByWeekAndDropOldData() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let values: [(Date, Double)] = [(daysAgo(200), 90), (daysAgo(8), 80), (daysAgo(9), 82), (daysAgo(1), 79)]
        let weeks = BodyTrend.weeklyAverages(values, now: now, calendar: cal)
        #expect(weeks.count == 2)
        #expect(weeks.last?.average == 79)
        #expect(BodyTrend.weekOverWeek(weeks) == -2)
    }

    @Test func slopeNeedsThreePointsOverTenDays() {
        #expect(BodyTrend.slopePerWeek([(daysAgo(3), 80), (daysAgo(1), 79)], now: now) == nil)
        let steady = series(start: 80, perWeek: -0.5)
        let slope = BodyTrend.slopePerWeek(steady, now: now) ?? 0
        #expect(abs(slope + 0.5) < 0.001)
    }

    @Test func paceComparesMeasuredWithPlannedRate() {
        // Cut at -0.5 %/week of 80 kg = -0.4 kg/week planned.
        let p = BodyTrend.pace(weights: series(start: 80, perWeek: -0.4), ratePctBw: -0.5, targetKg: 75, now: now)
        #expect(p.status == BodyTrend.PaceStatus.onPace)
        #expect(p.weeksToTarget.map { $0 > 9 && $0 < 11 } == true)

        let gaining = BodyTrend.pace(weights: series(start: 80, perWeek: 0.5), ratePctBw: -0.5, targetKg: 75, now: now)
        #expect(gaining.status == BodyTrend.PaceStatus.wrongWay)
        let crash = BodyTrend.pace(weights: series(start: 80, perWeek: -1.5), ratePctBw: -0.5, targetKg: nil, now: now)
        #expect(crash.status == BodyTrend.PaceStatus.tooFast)
        let empty = BodyTrend.pace(weights: [], ratePctBw: -0.5, targetKg: nil, now: now)
        #expect(empty.status == BodyTrend.PaceStatus.notEnoughData)
    }

    @Test func photoGuardrailsOneSetPerWeekAndTwelveKept() {
        #expect(ProgressPhotoStore.decision(existing: [], now: now) == .add)
        let recent = ProgressPhotoSet(date: daysAgo(3), angles: ["FRONT"])
        #expect(ProgressPhotoStore.decision(existing: [recent], now: now) == .replaceRecent(recent.id))
        var full: [ProgressPhotoSet] = []
        for i in 0..<12 { full.append(ProgressPhotoSet(date: daysAgo(Double(7 * (12 - i) + 7)), angles: ["FRONT"])) }
        #expect(ProgressPhotoStore.decision(existing: full, now: now) == .needsRoom(oldest: full[0].id))
    }

    @Test func photoStoreSavesReplacesAndDeletes() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = ProgressPhotoStore(root: dir)
        let first = try #require(store.save(photos: ["FRONT": Data([1, 2, 3])], now: daysAgo(10)))
        let second = try #require(store.save(photos: ["FRONT": Data([4]), "SIDE": Data([5])], now: daysAgo(2)))
        _ = store.save(photos: ["FRONT": Data([6])], now: now) // same week as `second`: replaces it
        #expect(store.sets().count == 2)
        #expect(store.photo(setId: second.id, angle: "SIDE") == nil)
        #expect(store.photo(setId: first.id, angle: "FRONT") == Data([1, 2, 3]))
        store.deleteAll()
        #expect(store.sets().isEmpty)
        try? FileManager.default.removeItem(at: dir)
    }

    @Test func bodyLogStoreDropsEmptyEntriesAndSorts() {
        let store = BodyLogStore(defaults: UserDefaults(suiteName: "body-log-test-\(UUID().uuidString)")!)
        store.upsert(BodyLogEntry(date: now, weightKg: 80))
        store.upsert(BodyLogEntry(date: daysAgo(5), waistCm: 84))
        store.upsert(BodyLogEntry(date: daysAgo(1)))
        #expect(store.entries().map(\.date) == [daysAgo(5), now])
        store.setTargets(BodyTargets(weightKg: 75))
        #expect(store.targets().weightKg == 75)
    }
}

@Suite("Body card summary (22 Dec feedback)")
struct BodyCardSummaryTests {
    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }

    @Test func bodyFatHeadlineShowsLatestReadingAndSource() {
        let entries = [
            BodyLogEntry(date: daysAgo(10), weightKg: 112, bfPct: 23.4, source: .scan),
            BodyLogEntry(date: daysAgo(2), weightKg: 112.5, bfPct: 22.6, source: .photoAI, bfLowPct: 20, bfHighPct: 25),
        ]
        let h = BodyCardSummary.bodyFatHeadline(entries, now: now, calendar: cal)
        #expect(h.value == "22.6")
        #expect(h.unit == "%")
        #expect(h.note.contains("Photo estimate"))
        #expect(h.note.contains("20–25"))
    }

    @Test func noBodyFatShowsDashAndHowToStart() {
        let h = BodyCardSummary.bodyFatHeadline([BodyLogEntry(date: daysAgo(1), weightKg: 80)], now: now, calendar: cal)
        #expect(h.value == "—")
        #expect(h.delta == nil)
    }

    @Test func weightHeadlineKeepsPaceNote() {
        let h = BodyCardSummary.weightHeadline([(daysAgo(1), 112.5)], paceNote: "On pace", now: now, calendar: cal)
        #expect(h.value == "112.5")
        #expect(h.unit == "KG")
        #expect(h.note == "On pace")
    }

    @Test func trendStartsAtFirstEntryNotWeekStart() {
        let values: [(Date, Double)] = [(daysAgo(3), 80), (daysAgo(2), 82)]
        let points = BodyCardSummary.trendPoints(values, now: now, calendar: cal)
        #expect(points.count >= 1)
        #expect(points.allSatisfy { $0.date >= daysAgo(3) })
    }

    @Test func dateDomainSpansOnlyLoggedDays() {
        let domain = BodyCardSummary.dateDomain([daysAgo(6), daysAgo(1)], calendar: cal)!
        #expect(domain.lowerBound == cal.startOfDay(for: daysAgo(6)))
        #expect(domain.upperBound <= cal.startOfDay(for: daysAgo(1)).addingTimeInterval(86_400))
        let single = BodyCardSummary.dateDomain([daysAgo(1)], calendar: cal)!
        #expect(single.lowerBound < daysAgo(1) && single.upperBound > daysAgo(1))
    }
}
