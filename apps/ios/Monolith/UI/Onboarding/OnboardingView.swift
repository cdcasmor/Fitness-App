import DesignSystem
import SwiftData
import SwiftUI

/// F-01 onboarding (prototype): experience, days, time zone (device default, changeable), equipment, units.
struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @State private var step = 0
    @State private var experience: Experience = .intermediate
    @State private var days = 4
    @State private var timezoneId = TimeZone.current.identifier
    @State private var equipment: Set<Equipment> = Set(Equipment.allCases)
    @State private var units: Units = .metric

    private let stepCount = 5

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            MonoLabel(text: "ATHLETE CONFIG // STEP \(step + 1) OF \(stepCount)", color: MonoColor.primary)
            ProgressView(value: Double(step + 1), total: Double(stepCount)).tint(MonoColor.primary)
            ScrollView { content.frame(maxWidth: .infinity, alignment: .leading) }
            PrimaryButton(title: step == stepCount - 1 ? "Generate my program" : "Continue",
                          enabled: !equipment.isEmpty) { next() }
            if step > 0 { SecondaryButton(title: "Back") { step -= 1 } }
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
    }

    @ViewBuilder private var content: some View {
        switch step {
        case 0:
            MonoHeading(text: "Your starting point")
            ForEach(Experience.allCases, id: \.self) { e in
                ChoiceTile(title: e.label, selected: experience == e) { experience = e }
            }
        case 1:
            MonoHeading(text: "Weekly commitment")
            HStack(spacing: MonoSpacing.s8) {
                ForEach(3...6, id: \.self) { d in
                    ChoiceTile(title: "\(d) DAYS", selected: days == d) { days = d }
                }
            }
        case 2:
            TimeZoneStep(timezoneId: $timezoneId)
        case 3:
            MonoHeading(text: "Your equipment")
            ForEach(Equipment.allCases, id: \.self) { e in
                ChoiceTile(title: e.label, selected: equipment.contains(e)) {
                    if equipment.contains(e) { equipment.remove(e) } else { equipment.insert(e) }
                }
            }
        default:
            MonoHeading(text: "Units")
            HStack(spacing: MonoSpacing.s8) {
                ChoiceTile(title: "KG", selected: units == .metric) { units = .metric }
                ChoiceTile(title: "LB", selected: units == .imperial) { units = .imperial }
            }
            MonoLabel(text: "Prototype shows kg; lb display comes later.")
        }
    }

    private func next() {
        guard step == stepCount - 1 else { step += 1; return }
        let profile = Profile(experience: experience, daysPerWeek: days, timezoneId: timezoneId,
                              units: units, equipment: Array(equipment))
        context.insert(profile)
        ProgramTemplate.build(owned: equipment).forEach { context.insert($0) }
        try? context.save()
    }
}

/// Time zone step: device zone pre-selected, searchable list to change it (D-31 PRD F-01).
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
