import DesignSystem
import SwiftData
import SwiftUI

/// Nutrition Hub (F-12, N0–N4): 28-day consistency heatmap, 4-macro Today's Fuel bars,
/// dashed AI camera tile, and today's food log. Keeps the native iOS glass tab bar.
struct NutritionView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var entries: [FoodEntry]
    @State private var adding = false
    @State private var editingTargets = false
    @State private var showingCameraPreview = false
    @State private var showMenu = false
    @State private var weekly = false

    private var cal: Calendar { NutritionDays.calendar(profile.timeZone) }
    private var today: [FoodEntry] { entries.filter { cal.isDateInToday($0.loggedAt) && $0.waterMl == 0 } }
    private var entryPairs: [(Date, Int)] { entries.map { ($0.loggedAt, $0.kcal) } }

    private var macroBars: [NutritionDays.MacroBar] {
        NutritionDays.macroBars(
            kcal: today.reduce(0) { $0 + $1.kcal },
            proteinG: today.reduce(0) { $0 + $1.proteinG },
            carbsG: today.reduce(0) { $0 + $1.carbsG },
            fatG: today.reduce(0) { $0 + $1.fatG },
            kcalTarget: profile.kcalTarget,
            proteinTargetG: profile.proteinTargetG,
            carbsTargetG: profile.carbsTargetG,
            fatTargetG: profile.fatTargetG
        )
    }

    private var heatmapIntensities: [NutritionDays.CellIntensity] {
        let days = (0..<28).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: .now) }
        return days.map { day in
            let dayKcal = NutritionDays.kcal(on: day, entries: entryPairs, tz: profile.timeZone)
            return NutritionDays.intensity(kcal: dayKcal, target: profile.kcalTarget)
        }
    }

    private var streakDays: Int {
        NutritionDays.currentStreak(entries: entryPairs, target: profile.kcalTarget, tz: profile.timeZone)
    }

    private var hasAnyTarget: Bool {
        profile.kcalTarget > 0 || profile.proteinTargetG > 0 || profile.carbsTargetG > 0 || profile.fatTargetG > 0
    }

    private var initials: String {
        let trimmed = profile.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.first.map { String($0).uppercased() } ?? "M"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: profile.timezoneId, color: MonoColor.primary)
                    MonoHeading(text: "Nutrition", size: MonoTypeSize.display2)
                }

                HStack {
                    MonoLabel(text: weekly ? "This week's fuel" : "Today's fuel", color: MonoColor.secondary)
                    Spacer()
                    DayWeekToggle(weekly: $weekly)
                }
                if weekly {
                    FuelWeekCard(summary: NutritionWeek.summary(entries: entryPairs, dailyTarget: profile.kcalTarget, calendar: cal),
                                 dailyTarget: profile.kcalTarget)
                } else {
                    TodaysFuelCard(bars: macroBars, hasTargets: hasAnyTarget) { editingTargets = true }
                }
                WaterCard(goalMl: NutritionWeek.waterGoalMl(weightKg: profile.weightKg))

                MonoLabel(text: "Photo meal log", color: MonoColor.secondary)
                VisionCameraTile { showingCameraPreview = true }

                todayLogSection

                    MonoLabel(text: "28-day consistency", color: MonoColor.secondary)
                    ConsistencyHeatmapCard(
                        intensities: heatmapIntensities,
                        streakDays: streakDays,
                        hasEntries: !entries.isEmpty,
                        hasTarget: profile.kcalTarget > 0
                    )
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showMenu) {
            AppMenuSheet(profile: profile)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $adding) {
            AddFoodSheet(profile: profile, entries: entries) {
                context.insert($0)
                adding = false
            }
        }
        .sheet(isPresented: $editingTargets) { TargetsSheet(profile: profile) }
        .sheet(isPresented: $showingCameraPreview) {
            AiFoodSheet(units: profile.units) { entry in
                context.insert(entry)
                showingCameraPreview = false
            }
        }
    }

    private var todayLogSection: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack {
                MonoLabel(text: "Today's log", color: MonoColor.secondary)
                Spacer()
                Button("+ ADD FOOD") { adding = true }
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .tracking(1)
                    .foregroundStyle(MonoColor.primary)
            }
            if today.isEmpty {
                Text("Nothing logged today. Tap + ADD FOOD to record a meal.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            } else {
                ForEach(today) { entry in
                    foodRow(entry)
                }
            }
        }
    }

    private func foodRow(_ entry: FoodEntry) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                Text(entry.name.uppercased())
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.textPrimary)
                Text("P \(Int(entry.proteinG))G · C \(Int(entry.carbsG))G · F \(Int(entry.fatG))G")
                    .font(MonoFont.mono(MonoTypeSize.label3))
                    .foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            MonoLabel(text: "\(entry.kcal) KCAL", color: MonoColor.primary)
        }
        .padding(MonoSpacing.s12)
        .monoGlassTile()
        .contextMenu {
            Button("Delete", role: .destructive) { context.delete(entry) }
        }
    }
}

/// G4: Stitch top app bar for Nutrition Hub.
struct NutritionTopBar: View {
    let initials: String
    let onTargetsTap: () -> Void

    var body: some View {
        HStack(spacing: MonoSpacing.s12) {
            Button(action: onTargetsTap) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: MonoTypeSize.title, weight: .semibold))
                    .foregroundStyle(MonoColor.textPrimary)
                    .frame(width: 36, height: 36)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .buttonStyle(.plain)
            Text("MONOLITH")
                .font(MonoFont.display(MonoTypeSize.headline2))
                .foregroundStyle(MonoColor.primary)
                .tracking(-0.5)
            Spacer()
            Text(initials)
                .font(MonoFont.mono(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.textPrimary)
                .frame(width: 36, height: 36)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous).stroke(MonoColor.primary, lineWidth: 1.5))
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.vertical, MonoSpacing.s8)
        .background(MonoColor.bgBase)
        .overlay(alignment: .bottom) { Rectangle().fill(MonoColor.surfaceHighest).frame(height: 1) }
    }
}
