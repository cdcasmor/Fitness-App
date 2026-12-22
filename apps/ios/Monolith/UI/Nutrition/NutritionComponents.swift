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
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: MonoSpacing.s4), count: 7), spacing: MonoSpacing.s4) {
                ForEach(Array(intensities.enumerated()), id: \.offset) { _, tier in
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(cellColor(for: tier))
                        .aspectRatio(1, contentMode: .fit)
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
        .monoGlassTile()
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
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color)
                .frame(width: 10, height: 10)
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
                ForEach(bars) { bar in MacroBarRow(bar: bar) }
            }
        }
        .padding(MonoSpacing.s12)
        .monoGlassTile()
    }
}

/// The 28-day calorie heatmap and streak Shown on the Fuel tab.
struct NutritionConsistencySection: View {
    @Bindable var profile: Profile
    let entries: [FoodEntry]

    var body: some View {
        let cal = NutritionDays.calendar(profile.timeZone)
        let pairs = entries.map { ($0.loggedAt, $0.kcal) }
        let days = (0..<28).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: .now) }
        ConsistencyHeatmapCard(
            intensities: days.map {
                NutritionDays.intensity(kcal: NutritionDays.kcal(on: $0, entries: pairs, tz: profile.timeZone),
                                        target: profile.kcalTarget)
            },
            streakDays: NutritionDays.currentStreak(entries: pairs, target: profile.kcalTarget, tz: profile.timeZone),
            hasEntries: !entries.isEmpty,
            hasTarget: profile.kcalTarget > 0
        )
    }
}
