import Foundation

/// What the Body card shows for the selected metric (weight or body fat), and where the trend sits in time.
/// Pure, so the Today and Progress cards and the Body screen chart agree (owner feedback, 22 Dec).
enum BodyCardSummary {
    struct Headline: Equatable, Sendable {
        /// Formatted number, e.g. "112.5"; "—" when nothing is logged for this metric.
        let value: String
        /// "KG" or "%".
        let unit: String
        /// Change vs the previous week, e.g. "+0.3 this week".
        let delta: String?
        /// One short line under the number: pace for weight, source for body fat, or how to start.
        let note: String
    }

    /// Weight headline: the latest weekly average, with week-over-week change and the pace status.
    static func weightHeadline(_ weights: [(Date, Double)], paceNote: String, now: Date = .now,
                               calendar: Calendar = .current) -> Headline {
        let weekly = BodyTrend.weeklyAverages(weights, now: now, calendar: calendar)
        guard let last = weekly.last else {
            return Headline(value: "—", unit: "KG", delta: nil, note: "Log your weight to start your trend")
        }
        return Headline(value: Format.kg(last.average), unit: "KG",
                        delta: BodyTrend.weekOverWeek(weekly).map { String(format: "%+.1f this week", $0) },
                        note: paceNote)
    }

    /// Body-fat headline: the latest reading (not a weekly average: readings are sparse), its change vs the
    /// previous week's average, and where the number came from.
    static func bodyFatHeadline(_ entries: [BodyLogEntry], now: Date = .now, calendar: Calendar = .current) -> Headline {
        let readings = entries.filter { $0.bfPct != nil && $0.date <= now }.sorted { $0.date < $1.date }
        guard let latest = readings.last, let pct = latest.bfPct else {
            return Headline(value: "—", unit: "%", delta: nil, note: "Add a scan or photo check-in to see body fat")
        }
        let weekly = BodyTrend.weeklyAverages(readings.compactMap { e in e.bfPct.map { (e.date, $0) } },
                                              now: now, calendar: calendar)
        return Headline(value: String(format: "%.1f", pct), unit: "%",
                        delta: BodyTrend.weekOverWeek(weekly).map { String(format: "%+.1f this week", $0) },
                        note: sourceNote(latest))
    }

    static func sourceNote(_ entry: BodyLogEntry) -> String {
        switch entry.source {
        case .photoAI:
            if let lo = entry.bfLowPct, let hi = entry.bfHighPct {
                return String(format: "Photo estimate · range %.0f–%.0f%%", lo, hi)
            }
            return "Photo estimate · ±3–5%"
        case .scan: return "From your scan"
        case .manual, .none: return "Logged by you"
        }
    }

    /// Weekly averages placed on the average date of that week's entries, so the line starts at the first
    /// real entry instead of the start of the calendar week (which left empty days on the chart).
    static func trendPoints(_ values: [(Date, Double)], weeks: Int = 12, now: Date = .now,
                            calendar: Calendar = .current) -> [(date: Date, value: Double)] {
        guard let cutoff = calendar.date(byAdding: .weekOfYear, value: -weeks, to: now) else { return [] }
        let recent = values.filter { $0.0 >= cutoff && $0.0 <= now }
        let grouped = Dictionary(grouping: recent) { calendar.dateInterval(of: .weekOfYear, for: $0.0)?.start ?? $0.0 }
        return grouped.values.map { items in
            let meanTime = items.map { $0.0.timeIntervalSince1970 }.reduce(0, +) / Double(items.count)
            return (Date(timeIntervalSince1970: meanTime), items.map(\.1).reduce(0, +) / Double(items.count))
        }
        .sorted { $0.date < $1.date }
    }

    /// X-axis range: first to last logged day (no empty lead-in). A single day gets a day either side.
    static func dateDomain(_ dates: [Date], calendar: Calendar = .current) -> ClosedRange<Date>? {
        guard let first = dates.min(), let last = dates.max() else { return nil }
        let start = calendar.startOfDay(for: first)
        let lastDay = calendar.startOfDay(for: last)
        guard lastDay > start else {
            let before = calendar.date(byAdding: .day, value: -1, to: start) ?? start
            let after = calendar.date(byAdding: .day, value: 1, to: start) ?? start
            return before...after
        }
        return start...(calendar.date(byAdding: .hour, value: 23, to: lastDay) ?? lastDay)
    }
}
