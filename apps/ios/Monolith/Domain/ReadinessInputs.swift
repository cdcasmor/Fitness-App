import Foundation

/// Pure helpers that turn daily HealthKit aggregates and MONOLITH logs into `Readiness` inputs
/// (docs/01_PRD.md F-03 §1–2). No HealthKit types here so everything is unit-testable.
enum ReadinessInputs {
    /// Overnight windows (20:00 → 12:00) belong to the morning's calendar day: shift +4 h.
    static func dayKey(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date.addingTimeInterval(4 * 3600))
    }

    /// AC2 / R13: overlapping sleep intervals from several sources are merged before summing.
    static func mergedMinutes(_ intervals: [DateInterval]) -> Double {
        let sorted = intervals.sorted { $0.start < $1.start }
        var total: TimeInterval = 0
        var current: DateInterval?
        for interval in sorted {
            if let c = current, interval.start <= c.end {
                current = DateInterval(start: c.start, end: max(c.end, interval.end))
            } else {
                if let c = current { total += c.duration }
                current = interval
            }
        }
        if let c = current { total += c.duration }
        return total / 60
    }

    /// AC2 / R13: workouts written by MONOLITH, or overlapping a logged session by ±5 min, are not external load.
    static func externalMinutes(_ workouts: [(interval: DateInterval, isOwn: Bool)], logged: [DateInterval]) -> Double {
        workouts.filter { w in
            !w.isOwn && !logged.contains { l in
                w.interval.start < l.end.addingTimeInterval(300) && l.start.addingTimeInterval(-300) < w.interval.end
            }
        }
        .reduce(0) { $0 + $1.interval.duration / 60 }
    }

    /// Acute load = external workout minutes in 24 h + previous day's steps / 1000 × 5.
    static func acuteLoad(externalMin: Double, stepsPrevDay: Double) -> Double {
        externalMin + stepsPrevDay / 1000 * 5
    }

    /// RPE signal: today = mean of the last 3 sessions' average RPE; baseline = earlier session averages.
    static func rpeSignal(sessionAverages: [Double]) -> Readiness.SignalInput? {
        guard sessionAverages.count >= 4 else {
            return sessionAverages.isEmpty ? nil : .init(today: nil, baseline: sessionAverages)
        }
        let last3 = sessionAverages.suffix(3)
        return .init(today: last3.reduce(0, +) / 3, baseline: Array(sessionAverages.dropLast(3)))
    }

    /// Splits a day-keyed series into today's value (with age) and the prior baseline days.
    static func signal(_ byDay: [Date: Double], today: Date, ageHours: Double = 0, calendar: Calendar = .current) -> Readiness.SignalInput {
        let key = calendar.startOfDay(for: today)
        let baseline = byDay.filter { $0.key < key }.sorted { $0.key < $1.key }.map(\.value)
        return .init(today: byDay[key], ageHours: ageHours, baseline: Array(baseline.suffix(Readiness.baselineWindow)))
    }
}
