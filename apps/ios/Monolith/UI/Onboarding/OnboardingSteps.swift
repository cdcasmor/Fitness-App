import DesignSystem
import SwiftData
import SwiftUI

/// Vertical 2 px Hyper-Lime section prefix matching Stitch `athlete_setup_final`.
struct OnboardingAccentHeader: View {
    let title: String

    var body: some View {
        HStack(spacing: MonoSpacing.s8) {
            Rectangle().fill(MonoColor.primary).frame(width: 3, height: 14)
            Text(title)
                .font(MonoFont.mono(MonoTypeSize.label2))
                .tracking(1)
                .foregroundStyle(MonoColor.textPrimary)
        }
        .padding(.top, MonoSpacing.s4)
    }
}

/// Pure formatting helpers for onboarding DOB and IANA timezone offsets.
enum OnboardingFormatting {
    static func dobDisplay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd MMM yyyy"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date).uppercased()
    }

    static func utcOffsetLabel(for identifier: String, at date: Date = .now) -> String {
        guard let tz = TimeZone(identifier: identifier) else { return "UTC+00:00" }
        let seconds = tz.secondsFromGMT(for: date)
        let sign = seconds >= 0 ? "+" : "-"
        let absSeconds = abs(seconds)
        let hours = absSeconds / 3600
        let minutes = (absSeconds % 3600) / 60
        return String(format: "UTC%@%02d:%02d", sign, hours, minutes)
    }
}

/// Step 5: Owned equipment selection.
struct EquipmentStep: View {
    @Bindable var draft: OnboardingDraft
    let next: () -> Void

    var body: some View {
        StepShell(index: 5, title: "Your equipment", next: "Continue →", enabled: !draft.equipment.isEmpty, action: next) {
            Text("MONOLITH maps every exercise slot to what you actually have available.")
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)
            OnboardingAccentHeader(title: "SELECT AVAILABLE EQUIPMENT")
            ForEach(Equipment.allCases, id: \.self) { eq in
                let active = draft.equipment.contains(eq)
                Button {
                    if active { draft.equipment.remove(eq) } else { draft.equipment.insert(eq) }
                } label: {
                    HStack {
                        Text(eq.label)
                            .font(MonoFont.mono(MonoTypeSize.label1))
                            .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                        Spacer()
                        Image(systemName: active ? "checkmark.square.fill" : "square")
                            .foregroundStyle(active ? MonoColor.primary : MonoColor.outlineGhost)
                    }
                    .padding(MonoSpacing.s12)
                    .background(active ? MonoColor.surfaceContainer : MonoColor.surfaceLow)
                    .overlay(alignment: .leading) {
                        if active { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                    }
                    .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Step 7: Final review and AI-assisted 6-week block generation with offline template fallback.
struct ReviewStep: View {
    @Environment(\.modelContext) private var context
    let draft: OnboardingDraft
    @State private var isGenerating = false
    @State private var statusNote: String?

    var body: some View {
        StepShell(
            index: 7,
            title: "Review",
            next: isGenerating ? "Generating program..." : "Generate my program →",
            enabled: draft.isAdult && !isGenerating,
            action: { Task { await create() } }
        ) {
            row("NAME", draft.displayName.isEmpty ? "—" : draft.displayName)
            row("GOAL", draft.goal.label)
            row("EXPERIENCE", draft.experience.label)
            row("DAYS / WEEK", "\(draft.days)")
            row("EQUIPMENT", draft.equipment.map(\.label).sorted().joined(separator: ", "))
            row("TIME ZONE", "\(draft.timezoneId) (\(OnboardingFormatting.utcOffsetLabel(for: draft.timezoneId)))")
            if isGenerating {
                HStack(spacing: MonoSpacing.s8) {
                    ProgressView().tint(MonoColor.primary)
                    MonoLabel(text: "Building your 6-week program...", color: MonoColor.primary)
                }
                .padding(.vertical, MonoSpacing.s8)
            } else if let statusNote {
                MonoLabel(text: statusNote, color: MonoColor.secondary)
            } else if AiAuthToken.loadAccessToken() == nil {
                MonoLabel(text: AiAuthError.signedOut.localizedDescription, color: MonoColor.secondary)
            } else {
                MonoLabel(text: "TAP BACK TO ADJUST ANYTHING. ALL SETTINGS CAN BE EDITED LATER IN PROFILE.")
            }
        }
    }

    private func row(_ key: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: key, color: MonoColor.secondary)
            Text(value).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func create() async {
        isGenerating = true
        statusNote = nil
        let request = AiProgramClient.Request(
            goal: draft.goal.rawValue,
            experience: draft.experience.rawValue,
            daysPerWeek: draft.days,
            equipment: draft.equipment.map(\.rawValue).sorted(),
            sessionLengthMin: 60,
            limitations: draft.limitations.isEmpty ? nil : draft.limitations
        )
        let response: AiProgramClient.ProgramResponse?
        do {
            response = try await AiProgramClient().generate(request: request)
        } catch AiAuthError.signedOut {
            statusNote = AiAuthError.signedOut.localizedDescription
            response = nil
        } catch {
            statusNote = "Offline — created starter template on device."
            response = nil
        }

        let profile = draft.makeProfile()
        profile.updatedAt = .now
        context.insert(profile)
        if let response {
            AiProgramClient.buildPlannedExercises(from: response, owned: draft.equipment)
                .forEach { context.insert($0) }
            ProgramStore.ensureSixWeekProgram(in: context, profile: profile)
        } else {
            let program = ProgramTemplate.buildProgram(
                owned: draft.equipment, goal: draft.goal, daysPerWeek: draft.days
            )
            context.insert(program)
        }
        try? context.save()
        Task { await AuthManager.shared.syncNow(in: context) }
        isGenerating = false
    }
}
