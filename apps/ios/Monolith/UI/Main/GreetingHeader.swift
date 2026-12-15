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
            HStack(spacing: MonoSpacing.s12) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: MonoSpacing.s4) {
                        Text(["M", "T", "W", "T", "F", "S", "S"][i])
                            .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                        Circle()
                            .fill(trainedDays.contains(i) ? MonoColor.primary : Color.clear)
                            .overlay(Circle().stroke(i == todayIndex ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 2))
                            .frame(width: 22, height: 22)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(trainedDays.contains(i) ? "Trained" : (i == todayIndex ? "Today" : "Not trained"))
                }
            }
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
