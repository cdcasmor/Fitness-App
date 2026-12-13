import DesignSystem
import SwiftUI

/// N1: 28-day consistency heatmap with lime intensity cells, CURRENT STREAK chip, legend, and empty copy.
struct ConsistencyHeatmapCard: View {
    let intensities: [NutritionDays.CellIntensity]
    let streakDays: Int
    let hasEntries: Bool
    let hasTarget: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack(alignment: .center) {
                MonoLabel(text: "28-DAY CONSISTENCY", color: MonoColor.secondary)
                Spacer()
                HStack(spacing: MonoSpacing.s4) {
                    Text("CURRENT STREAK")
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.secondary)
                    Text("\(streakDays)D")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(streakDays > 0 ? MonoColor.primary : MonoColor.textPrimary)
                }
                .padding(.horizontal, MonoSpacing.s8)
                .padding(.vertical, MonoSpacing.s4)
                .background(MonoColor.surfaceLow)
                .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MonoSpacing.s4), count: 7), spacing: MonoSpacing.s4) {
                ForEach(Array(intensities.enumerated()), id: \.offset) { _, tier in
                    Rectangle()
                        .fill(cellColor(for: tier))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost.opacity(0.35), lineWidth: 0.5))
                }
            }

            HStack(spacing: MonoSpacing.s12) {
                legendItem(color: MonoColor.surfaceLow, label: "NONE")
                legendItem(color: MonoColor.primary.opacity(0.35), label: "LOGGED")
                legendItem(color: MonoColor.primary, label: "ON TARGET ±10%")
                Spacer()
            }

            if !hasEntries || !hasTarget {
                Text(!hasTarget
                     ? "Set daily targets below so on-target days (±10%) light up in lime."
                     : "Log your first meal today to start building your 28-day streak.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func cellColor(for tier: NutritionDays.CellIntensity) -> Color {
        switch tier {
        case .none: MonoColor.surfaceLow
        case .partial: MonoColor.primary.opacity(0.35)
        case .onTarget: MonoColor.primary
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: MonoSpacing.s4) {
            Rectangle()
                .fill(color)
                .frame(width: 10, height: 10)
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 0.5))
            Text(label)
                .font(MonoFont.mono(MonoTypeSize.label3))
                .foregroundStyle(MonoColor.secondary)
        }
    }
}

/// N2: `02. TODAY'S FUEL` four-bar macro telemetry card (CALORIES / PROTEIN / CARBS / FAT).
struct TodaysFuelCard: View {
    let bars: [NutritionDays.MacroBar]
    let hasTargets: Bool
    let onEditTargets: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Daily macros", color: MonoColor.secondary)
                Spacer()
                Button(action: onEditTargets) {
                    Text(hasTargets ? "EDIT TARGETS" : "SET TARGETS")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(1)
                        .foregroundStyle(MonoColor.primary)
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: MonoSpacing.s12) {
                ForEach(bars) { bar in
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        HStack {
                            Text(bar.label)
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .tracking(1)
                                .foregroundStyle(MonoColor.textPrimary)
                            Spacer()
                            Text(bar.readout)
                                .font(MonoFont.mono(MonoTypeSize.label2))
                                .foregroundStyle(bar.current > 0 ? MonoColor.primary : MonoColor.secondary)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Rectangle().fill(MonoColor.surfaceHighest)
                                Rectangle()
                                    .fill(barTint(for: bar.id))
                                    .frame(width: geo.size.width * bar.progress)
                            }
                        }
                        .frame(height: 8)
                    }
                }
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func barTint(for id: String) -> Color {
        switch id {
        case "kcal": MonoColor.primary
        case "protein": MonoColor.tertiary
        case "carbs": MonoColor.primaryDim
        default: MonoColor.secondary
        }
    }
}

/// N3: Dashed camera button tile matching Stitch Nutrition Hub (AI vision ships in M6).
struct VisionCameraTile: View {
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: MonoSpacing.s12) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: MonoTypeSize.headline1, weight: .regular))
                    .foregroundStyle(MonoColor.primary)
                    .frame(width: 44, height: 44)
                    .background(MonoColor.surfaceContainer)
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    HStack {
                        Text("SCAN MEAL WITH CAMERA")
                            .font(MonoFont.mono(MonoTypeSize.label1))
                            .tracking(1)
                            .foregroundStyle(MonoColor.textPrimary)
                        Spacer()
                        MonoLabel(text: "Coming soon", color: MonoColor.primary)
                    }
                    Text("Snap a photo, confirm AI portions, log macros in one tap.")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(MonoSpacing.s12)
            .frame(maxWidth: .infinity, alignment: .leading)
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
}
