import Foundation

/// Pure body-trend math: weekly averages, measured pace vs the goal's planned pace, goal projection.
enum BodyTrend {
    struct WeekPoint: Equatable, Sendable {
        let weekStart: Date
        let average: Double
    }

    enum PaceStatus: String, Equatable, Sendable {
        case onPace = "On pace"
        case tooFast = "Faster than planned"
        case tooSlow = "Slower than planned"
        case wrongWay = "Moving the wrong way"
        case notEnoughData = "Log 3+ weigh-ins over 2 weeks"
    }

    struct Pace: Equatable, Sendable {
        /// Measured change in kg per week (negative = losing).
        let actualKgPerWeek: Double?
        /// Planned change from the goal's weekly rate (negative = losing).
        let plannedKgPerWeek: Double
        let status: PaceStatus
        /// Weeks until the target weight at the measured pace, when heading towards it.
        let weeksToTarget: Double?
    }

    /// Average of each calendar week that has values, oldest first, at most `weeks` weeks back.
    static func weeklyAverages(_ values: [(Date, Double)], weeks: Int = 12, now: Date = .now,
                               calendar: Calendar = .current) -> [WeekPoint] {
        guard let cutoff = calendar.date(byAdding: .weekOfYear, value: -weeks, to: now) else { return [] }
        let recent = values.filter { $0.0 >= cutoff && $0.0 <= now }
        let grouped = Dictionary(grouping: recent) { calendar.dateInterval(of: .weekOfYear, for: $0.0)?.start ?? $0.0 }
        return grouped.map { start, items in
            WeekPoint(weekStart: start, average: items.map(\.1).reduce(0, +) / Double(items.count))
        }
        .sorted { $0.weekStart < $1.weekStart }
    }

    /// Least-squares slope in units per week over the last `days` days; nil with < 3 points or < 10 days span.
    static func slopePerWeek(_ values: [(Date, Double)], days: Int = 28, now: Date = .now) -> Double? {
        let start = now.addingTimeInterval(-Double(days) * 86_400)
        let pts = values.filter { $0.0 >= start && $0.0 <= now }
        guard pts.count >= 3, let first = pts.map(\.0).min(), let last = pts.map(\.0).max(),
              last.timeIntervalSince(first) >= 10 * 86_400 else { return nil }
        let xs = pts.map { $0.0.timeIntervalSince(first) / (7 * 86_400) }
        let ys = pts.map(\.1)
        let mx = xs.reduce(0, +) / Double(xs.count), my = ys.reduce(0, +) / Double(ys.count)
        let den = zip(xs, xs).map { ($0 - mx) * ($1 - mx) }.reduce(0, +)
        guard den > 0 else { return nil }
        return zip(xs, ys).map { ($0 - mx) * ($1 - my) }.reduce(0, +) / den
    }

    /// Compares measured weight change with the planned weekly rate (`ratePctBw`, signed, % of body weight).
    static func pace(weights: [(Date, Double)], ratePctBw: Double, targetKg: Double?, now: Date = .now) -> Pace {
        let current = weights.last?.1 ?? 0
        let planned = current * ratePctBw / 100
        guard let actual = slopePerWeek(weights, now: now) else {
            return Pace(actualKgPerWeek: nil, plannedKgPerWeek: planned, status: .notEnoughData, weeksToTarget: nil)
        }
        let tolerance = max(0.15, abs(planned) * 0.35)
        let status: PaceStatus
        if abs(actual - planned) <= tolerance {
            status = .onPace
        } else if planned != 0, actual * planned < 0, abs(actual) > 0.1 {
            status = .wrongWay
        } else if abs(actual) > abs(planned) {
            status = .tooFast
        } else {
            status = .tooSlow
        }
        var weeks: Double?
        if let targetKg, abs(actual) > 0.02 {
            let w = (targetKg - current) / actual
            weeks = w > 0 ? w : nil
        }
        return Pace(actualKgPerWeek: actual, plannedKgPerWeek: planned, status: status, weeksToTarget: weeks)
    }

    /// Change between the latest week's average and the week before (nil without two weeks of data).
    static func weekOverWeek(_ points: [WeekPoint]) -> Double? {
        guard points.count >= 2 else { return nil }
        return points[points.count - 1].average - points[points.count - 2].average
    }

    /// When the target weight is reached at the measured pace; nil when not heading there or over 2 years out.
    static func goalDate(weeksToTarget: Double?, now: Date = .now, calendar: Calendar = .current) -> Date? {
        guard let weeks = weeksToTarget, weeks > 0, weeks <= 104 else { return nil }
        return calendar.date(byAdding: .day, value: Int((weeks * 7).rounded()), to: now)
    }
}
