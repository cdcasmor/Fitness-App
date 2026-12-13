import DesignSystem
import SwiftUI

/// Time zone: device zone pre-selected, searchable list to change it (PRD F-01).
struct TimeZoneStep: View {
    @Binding var timezoneId: String
    @State private var changing = false
    @State private var query = ""

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoHeading(text: "Your time zone")
            Text("Used for daily nutrition totals and check-in reminders. Detected from this device.")
                .font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                if timezoneId == TimeZone.current.identifier {
                    MonoLabel(text: "DETECTED", color: MonoColor.primary)
                }
                Text(timezoneId).font(MonoFont.display(MonoTypeSize.headline2))
                    .foregroundStyle(MonoColor.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .monoCard()
            SecondaryButton(title: changing ? "Done" : "Change") { changing.toggle() }
            if changing {
                TextField("Search time zones", text: $query)
                    .font(MonoFont.mono()).padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceLow).foregroundStyle(MonoColor.textPrimary)
                ForEach(matches, id: \.self) { id in
                    ChoiceTile(title: id, selected: id == timezoneId) { timezoneId = id }
                }
            }
        }
    }

    private var matches: [String] {
        let all = TimeZone.knownTimeZoneIdentifiers
        let filtered = query.isEmpty ? all : all.filter { $0.localizedCaseInsensitiveContains(query) }
        return Array(filtered.prefix(12))
    }
}
