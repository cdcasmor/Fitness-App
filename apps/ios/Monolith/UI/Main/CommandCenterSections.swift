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
                    .background(MonoColor.surfaceLow)
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
                    .background(MonoColor.surfaceContainer)
                    .overlay(Rectangle().stroke(MonoColor.primary, lineWidth: 1))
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
                ForEach(summary.bars) { bar in
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        HStack {
                            Text(bar.label)
                                .font(MonoFont.mono(MonoTypeSize.label3))
                                .tracking(1)
                                .foregroundStyle(MonoColor.secondary)
                            Spacer()
                            Text(bar.readout)
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .foregroundStyle(bar.current > 0 ? MonoColor.textPrimary : MonoColor.secondary)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Rectangle().fill(MonoColor.surfaceHighest)
                                Rectangle()
                                    .fill(barColor(for: bar.id))
                                    .frame(width: geo.size.width * bar.progress)
                            }
                        }
                        .frame(height: 6)
                    }
                }
            }
            if !summary.hasTargets || !summary.hasEntries {
                Text(!summary.hasTargets
                     ? "Set calorie and protein targets in Nutrition to track daily adherence."
                     : "Log meals in Nutrition to populate today's adherence bars.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func barColor(for id: String) -> Color {
        switch id {
        case "kcal": MonoColor.primary
        case "protein": MonoColor.tertiary
        case "carbs": MonoColor.primaryDim
        default: MonoColor.secondary
        }
    }
}

/// C4: Body Composition Tracker with dashed "UPLOAD PROGRESS PICTURE" tile.
struct BodyCompTrackerCard: View {
    let onUploadTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Body composition tracker", color: MonoColor.textPrimary)
                Spacer()
                MonoLabel(text: "Preview", color: MonoColor.primary)
            }
            Button(action: onUploadTap) {
                VStack(spacing: MonoSpacing.s8) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: MonoTypeSize.headline1, weight: .regular))
                        .foregroundStyle(MonoColor.primary)
                    Text("UPLOAD PROGRESS PICTURE")
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .tracking(1)
                        .foregroundStyle(MonoColor.textPrimary)
                    Text("Photo-based body-fat trend with DEXA / scan anchors.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, MonoSpacing.s24)
                .padding(.horizontal, MonoSpacing.s12)
                .background(MonoColor.surfaceLow)
                .overlay(
                    Rectangle()
                        .strokeBorder(
                            MonoColor.outlineGhost,
                            style: StrokeStyle(lineWidth: 1, dash: [6, 4])
                        )
                )
            }
            .buttonStyle(.plain)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
                        .background(MonoColor.surfaceLow)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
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
