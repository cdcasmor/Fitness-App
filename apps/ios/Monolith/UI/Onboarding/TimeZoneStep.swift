import DesignSystem
import SwiftUI

/// Step 6 (`onboarding_time_zone_1`): detected device zone with 2 px lime left accent,
/// UTC offset readout, and Stitch IANA search list.
struct TimeZoneStep: View {
    @Binding var timezoneId: String
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var isDeviceZone: Bool { timezoneId == TimeZone.current.identifier }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoHeading(text: "Your time zone", size: MonoTypeSize.display2)
                Text("Used for daily nutrition totals and check-in reminders. Detected from this device.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }

            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                HStack {
                    MonoLabel(text: isDeviceZone ? "DETECTED" : "SELECTED", color: MonoColor.primary)
                        .padding(.horizontal, MonoSpacing.s8)
                        .padding(.vertical, MonoSpacing.s4)
                        .background(MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                    Spacer()
                    MonoLabel(text: "IANA_SYNC", color: MonoColor.secondary)
                }
                Text(timezoneId)
                    .font(MonoFont.display(MonoTypeSize.headline1))
                    .foregroundStyle(MonoColor.textPrimary)
                Text(OnboardingFormatting.utcOffsetLabel(for: timezoneId))
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MonoSpacing.s16)
            .background(MonoColor.surfaceContainer)
            .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))

            HStack {
                MonoLabel(text: "CHANGE", color: MonoColor.primary)
                Spacer()
                MonoLabel(text: isDeviceZone ? "AUTO_LOCK: ON" : "AUTO_LOCK: MANUAL", color: MonoColor.secondary)
            }

            HStack(spacing: MonoSpacing.s8) {
                TextField(
                    "",
                    text: $query,
                    prompt: Text("Search IANA time zones...")
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                )
                .focused($searchFocused)
                .font(MonoFont.mono(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                Text("INPUT_01")
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(searchFocused ? MonoColor.primary : MonoColor.secondary)
            }
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceHigh)
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
            .overlay(alignment: .bottom) {
                if searchFocused || !query.isEmpty { Rectangle().fill(MonoColor.primary).frame(height: 2) }
            }

            VStack(spacing: MonoSpacing.s8) {
                ForEach(matches, id: \.self) { id in
                    let selected = id == timezoneId
                    Button { timezoneId = id } label: {
                        HStack {
                            Text(id)
                                .font(MonoFont.mono(MonoTypeSize.label1))
                                .foregroundStyle(selected ? MonoColor.primary : MonoColor.textPrimary)
                            Spacer()
                            Text(OnboardingFormatting.utcOffsetLabel(for: id))
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .foregroundStyle(selected ? MonoColor.primary : MonoColor.secondary)
                        }
                        .padding(MonoSpacing.s12)
                        .background(selected ? MonoColor.surfaceContainer : MonoColor.surfaceLow)
                        .overlay(alignment: .leading) {
                            if selected { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                        }
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var matches: [String] {
        let defaults = ["Europe/London", "America/New_York", "America/Chicago", "America/Los_Angeles", timezoneId]
        let uniqueDefaults = Array(NSOrderedSet(array: defaults)).compactMap { $0 as? String }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return uniqueDefaults }
        return Array(
            TimeZone.knownTimeZoneIdentifiers
                .filter { $0.localizedCaseInsensitiveContains(trimmed) }
                .prefix(12)
        )
    }
}
