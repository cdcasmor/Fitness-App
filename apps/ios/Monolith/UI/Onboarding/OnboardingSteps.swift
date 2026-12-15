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

/// Step 4 (U2): Final review showing calculated Mifflin-St Jeor TDEE/macros, inline time zone, and plan build.
struct ReviewStep: View {
    @Environment(\.modelContext) private var context
    @Bindable var draft: OnboardingDraft
    @State private var isGenerating = false
    @State private var statusNote: String?
    @State private var showTimezoneSheet = false

    private var tdee: TdeeResult { draft.computedTdee() }

    var body: some View {
        StepShell(
            index: 4,
            title: "Your plan & targets",
            next: isGenerating ? "Building your plan..." : "Create my program →",
            enabled: draft.isAdult && !tdee.hasBlocker && !isGenerating,
            action: { Task { await create() } }
        ) {
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                MonoLabel(text: "DAILY NUTRITION TARGETS (MIFFLIN-ST JEOR)", color: MonoColor.primary)
                HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s8) {
                    Text("\(tdee.targetKcal)")
                        .font(MonoFont.mono(MonoTypeSize.display2))
                        .foregroundStyle(MonoColor.textPrimary)
                    MonoLabel(text: "KCAL / DAY · TDEE \(tdee.tdeeKcal) · BMR \(tdee.bmrKcal)", color: MonoColor.secondary)
                }
                HStack(spacing: MonoSpacing.s16) {
                    macroChip("PROTEIN", "\(tdee.proteinG)g")
                    macroChip("CARBS", "\(tdee.carbsG)g")
                    macroChip("FAT", "\(tdee.fatG)g")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }

            ForEach(tdee.safeguards) { item in
                Text(item.message).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }

            row("BODY GOAL", "\(draft.bodyGoal.label) (\(String(format: "%+.2g%%", draft.weeklyRatePctBw)) BW/wk)")
            row("TRAINING GOAL", "\(draft.goal.label) · \(draft.days)d/wk · \(draft.sessionLengthMin) min")
            row("ACTIVITY", "\(draft.activityJob.label) · \(draft.dailySteps) steps/day")

            Button { showTimezoneSheet = true } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        MonoLabel(text: "TIME ZONE", color: MonoColor.secondary)
                        Text("\(draft.timezoneId) (\(OnboardingFormatting.utcOffsetLabel(for: draft.timezoneId)))")
                            .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                    }
                    Spacer()
                    MonoLabel(text: "CHANGE", color: MonoColor.primary)
                }
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .buttonStyle(.plain)

            if isGenerating {
                HStack(spacing: MonoSpacing.s8) {
                    ProgressView().tint(MonoColor.primary)
                    MonoLabel(text: "Building your 6-week program...", color: MonoColor.primary)
                }
            } else if let statusNote {
                MonoLabel(text: statusNote, color: MonoColor.secondary)
            }
        }
        .sheet(isPresented: $showTimezoneSheet) {
            NavigationStack {
                ScrollView { TimeZoneStep(timezoneId: $draft.timezoneId).padding(MonoSpacing.s16) }
                    .monoScreen()
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("DONE") { showTimezoneSheet = false } } }
            }
        }
    }

    private func macroChip(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            MonoLabel(text: label, color: MonoColor.secondary)
            Text(value).font(MonoFont.mono(MonoTypeSize.headline2)).foregroundStyle(MonoColor.primary)
        }
    }

    private func row(_ key: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            MonoLabel(text: key, color: MonoColor.secondary)
            Text(value).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func create() async {
        isGenerating = true; statusNote = nil
        let request = AiProgramClient.Request(
            goal: draft.goal.rawValue, experience: draft.experience.rawValue,
            daysPerWeek: draft.days, equipment: draft.equipment.map(\.rawValue).sorted(),
            sessionLengthMin: draft.sessionLengthMin,
            limitations: draft.limitations.isEmpty ? nil : draft.limitations
        )
        let response: AiProgramClient.ProgramResponse?
        do {
            response = try await AiProgramClient().generate(request: request)
        } catch AiAuthError.signedOut {
            statusNote = AiAuthError.signedOut.localizedDescription; response = nil
        } catch {
            statusNote = "Offline — created starter template on device."; response = nil
        }

        let profile = draft.makeProfile()
        profile.updatedAt = .now
        context.insert(profile)
        if let response {
            AiProgramClient.buildPlannedExercises(from: response, owned: draft.equipment).forEach { context.insert($0) }
            ProgramStore.ensureSixWeekProgram(in: context, profile: profile)
        } else {
            context.insert(ProgramTemplate.buildProgram(owned: draft.equipment, goal: draft.goal, daysPerWeek: draft.days))
        }
        try? context.save()
        Task { await AuthManager.shared.syncNow(in: context) }
        isGenerating = false
    }
}
