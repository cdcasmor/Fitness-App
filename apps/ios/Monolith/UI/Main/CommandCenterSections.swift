import DesignSystem
import SwiftUI

/// G4: Stitch top app bar with menu icon, bold-italic lime MONOLITH wordmark, and square avatar badge.
struct CommandCenterTopBar: View {
    let initials: String
    let onMenuTap: () -> Void
    let onAvatarTap: () -> Void

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            Button(action: onMenuTap) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: MonoTypeSize.title, weight: .semibold))
                    .foregroundStyle(MonoColor.textPrimary)
                    .frame(width: 36, height: 36)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("System status")

            Text("MONOLITH")
                .font(MonoFont.display(MonoTypeSize.headline2))
                .foregroundStyle(MonoColor.primary)
                .tracking(-0.5)

            Spacer()

            Button(action: onAvatarTap) {
                Text(initials)
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
                    .frame(width: 36, height: 36)
                    .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous).stroke(MonoColor.primary, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Athlete profile summary")
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s8)
        .background(MonoColor.bgBase)
        .overlay(alignment: .bottom) {
            Rectangle().fill(MonoColor.surfaceHighest).frame(height: 1)
        }
    }
}

/// C3: Live metabolic adherence bars computed from on-device Nutrition `FoodEntry` logs.
struct MetabolicAdherenceCard: View {
    let summary: CommandCenterMetrics.MetabolicSummary

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "TODAY'S FUEL ADHERENCE", color: MonoColor.secondary)
                Spacer()
                if let pct = summary.adherencePercent {
                    MonoLabel(text: "\(pct)% ON TARGET", color: MonoColor.primary)
                } else {
                    MonoLabel(text: "NO TARGETS SET", color: MonoColor.secondary)
                }
            }
            VStack(spacing: MonoSpacing.s8) {
                ForEach(summary.bars) { bar in MacroBarRow(bar: bar, height: 6) }
            }
            if !summary.hasTargets || !summary.hasEntries {
                Text(!summary.hasTargets
                     ? "Set your targets in Nutrition to track daily adherence."
                     : "Log meals in Nutrition to populate today's adherence bars.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s16)
        .monoGlassTile()
    }
}

/// Info sheet for upcoming M5/M6 modules or quick system status so no button is a dead end.
struct CommandCenterInfoSheet: View {
    let tag: String
    let title: String
    let detail: String
    let footer: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            HStack {
                MonoLabel(text: tag, color: MonoColor.primary)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: MonoTypeSize.body, weight: .semibold))
                        .foregroundStyle(MonoColor.secondary)
                        .frame(width: 36, height: 36)
                        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            MonoHeading(text: title, size: MonoTypeSize.display3)
            Text(detail)
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
            MonoLabel(text: footer, color: MonoColor.secondary)
            Spacer()
            PrimaryButton(title: "Done") { dismiss() }
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
    }
}

enum CommandCenterModal: String, Identifiable {
    case healthKit, systemStatus
    var id: String { rawValue }

    var tag: String {
        switch self {
        case .healthKit: "Apple Health"
        case .systemStatus: "Active block"
        }
    }

    var title: String {
        switch self {
        case .healthKit: "Connect Apple Health"
        case .systemStatus: "Your Training Block"
        }
    }

    func detail(for profile: Profile) -> String {
        switch self {
        case .healthKit:
            "Apple Health connects HRV, sleep, resting heart rate, and strain to calculate your daily readiness score. Until then, your training loads progress from your logged RPE."
        case .systemStatus:
            "Goal: \(profile.goal.label)\nBlock: Week \(profile.week) of 6 (\(profile.daysPerWeek) days/wk)\nCompleted sessions: \(profile.completedSessions)"
        }
    }

    var footer: String {
        switch self {
        case .healthKit: "Progression currently runs from your logged RPE."
        case .systemStatus: "Stored privately on this device"
        }
    }
}
