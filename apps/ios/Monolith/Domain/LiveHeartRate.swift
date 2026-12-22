import Foundation

/// A heart rate with the moment it was measured (D-79, owner 22 Dec): the phone showed 153 while the watch
/// said 129, because Apple Health only syncs every few minutes and nothing checked the reading's age.
struct HeartRateReading: Equatable, Sendable {
    let bpm: Double
    let at: Date
}

enum LiveHeartRate {
    /// Readings this fresh are shown as live.
    static let liveSeconds: TimeInterval = 30
    /// Older than this says nothing about now, so it isn't shown at all.
    static let hideAfterSeconds: TimeInterval = 600

    static func newest(_ a: HeartRateReading?, _ b: HeartRateReading?) -> HeartRateReading? {
        [a, b].compactMap { $0 }.max { $0.at < $1.at }
    }

    static func isLive(_ r: HeartRateReading, now: Date) -> Bool { now.timeIntervalSince(r.at) <= liveSeconds }

    /// "Heart rate 129 BPM" when live, "153 BPM · 2 min ago" when not, nothing when it's too old.
    static func text(_ r: HeartRateReading?, now: Date) -> (text: String, live: Bool)? {
        guard let r else { return nil }
        let age = max(0, now.timeIntervalSince(r.at))
        let bpm = Int(r.bpm.rounded())
        if age <= liveSeconds { return ("Heart rate \(bpm) BPM", true) }
        guard age <= hideAfterSeconds else { return nil }
        return (age < 90 ? "\(bpm) BPM · 1 min ago" : "\(bpm) BPM · \(Int((age / 60).rounded())) min ago", false)
    }

    /// The latest reading from the watch or Apple Health.
    @MainActor static var current: HeartRateReading? {
        newest(WatchSessionBridge.shared.heartRate, HealthService.shared.liveHeartRate)
    }

    /// For the Lock Screen, which can't age a number by itself: only a live one.
    @MainActor static func liveBpm(now: Date = .now) -> Int? {
        current.flatMap { isLive($0, now: now) ? Int($0.bpm.rounded()) : nil }
    }
}

/// Whether the watch picked up the workout, and what to say when it didn't.
enum WatchStart {
    enum Problem: Equatable, Sendable { case notInstalled, failed(String), noAnswer }

    /// Time for watchOS to open the app and start recording.
    static let answerSeconds: TimeInterval = 25

    static func problem(usesWatch: Bool, isPaired: Bool, isInstalled: Bool, requestedAt: Date?, confirmed: Bool,
                        error: String?, now: Date) -> Problem? {
        guard usesWatch, isPaired, !confirmed, let requestedAt else { return nil }
        if !isInstalled { return .notInstalled }
        if let error { return .failed(error) }
        return now.timeIntervalSince(requestedAt) > answerSeconds ? .noAnswer : nil
    }
}
