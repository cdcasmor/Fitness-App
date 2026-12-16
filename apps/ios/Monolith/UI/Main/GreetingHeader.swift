import DesignSystem
import SwiftUI

/// R4-6 / D-39: personal greeting + Mon–Sun activity dots (replaces "Ready").
struct GreetingHeader: View {
    let firstName: String
    let week: Int
    let todayLabel: String
    let trainedDays: Set<Int>   // weekday indices 0 = Monday … 6 = Sunday, this week

    private var todayIndex: Int { (Calendar(identifier: .iso8601).component(.weekday, from: .now) + 5) % 7 }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: "Week \(week) of 6" + (week == 6 ? " · Deload" : ""), color: MonoColor.primary)
            Text(firstName.isEmpty ? "Hello," : "Hello \(firstName),")
                .font(MonoFont.display(MonoTypeSize.display2)).foregroundStyle(MonoColor.textPrimary)
            Text("Today: \(todayLabel)").font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
            // Mon–Sun dots removed: the Weekly target card below shows the week (Cesar, 16 Dec).
        }
    }

    /// Weekday indices (Mon = 0) with a logged session in the current ISO week. Pure, tested.
    static func trainedDays(_ dates: [Date], now: Date = .now, calendar: Calendar = Calendar(identifier: .iso8601)) -> Set<Int> {
        var cal = Calendar(identifier: .iso8601)
        cal.timeZone = calendar.timeZone
        guard let week = cal.dateInterval(of: .weekOfYear, for: now) else { return [] }
        return Set(dates.filter { week.contains($0) }.map { (cal.component(.weekday, from: $0) + 5) % 7 })
    }
}
