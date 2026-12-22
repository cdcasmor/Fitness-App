import DesignSystem
import SwiftData
import SwiftUI

/// Fuel tab (F-12): today's macros (or the week), close-your-macros in the evening, water, and today's log.
/// One + opens every way of logging food. The 28-day consistency heatmap sits under the log (moved back from Progress, 22 Dec).
struct NutritionView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) var context
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) var entries: [FoodEntry]
    @Query(sort: \CustomFood.updatedAt, order: .reverse) var customFoods: [CustomFood]
    @State private var adding: AddFoodSheet.Start?
    @State private var editingTargets = false
    @State private var showingCameraPreview = false
    @State private var weekly = false

    var cal: Calendar { NutritionDays.calendar(profile.timeZone) }
    var today: [FoodEntry] { entries.filter { cal.isDateInToday($0.loggedAt) && $0.waterMl == 0 } }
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

    private var hasAnyTarget: Bool {
        profile.kcalTarget > 0 || profile.proteinTargetG > 0 || profile.carbsTargetG > 0 || profile.fatTargetG > 0
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    TabHeader(label: profile.bodyGoal.label, title: "Fuel", profile: profile)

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
                        if let closer { closer }
                    }
                    WaterCard(goalMl: NutritionWeek.waterGoalMl(weightKg: profile.weightKg))

                    todayLogSection

                    MonoLabel(text: "Consistency", color: MonoColor.secondary)
                    NutritionConsistencySection(profile: profile, entries: entries)
                }
                .padding(MonoSpacing.s16)
                .padding(.bottom, MonoFabLabel.scrollClearance)
            }

            QuickActionButton(actions: [
                QuickAction(id: "food-barcode", title: "Scan a barcode", systemImage: "barcode.viewfinder") { adding = .barcode },
                QuickAction(id: "food-photo", title: "Photo of your meal", systemImage: "camera",
                            subtitle: "AI estimates the macros") { showingCameraPreview = true },
                QuickAction(id: "food-custom", title: "Custom entry", systemImage: "square.and.pencil",
                            subtitle: "Type calories and macros") { adding = .quickAdd },
                QuickAction(id: "food-search", title: "Search foods", systemImage: "magnifyingglass") { adding = .search },
            ], accessibilityLabel: "Add food") {
                MonoFabLabel()
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: entries.count, initial: true) { _, _ in WidgetSync.daily(profile: profile, food: entries, logDates: nil) }
        .sheet(item: $adding) { start in
            AddFoodSheet(profile: profile, entries: entries, onAdd: {
                context.insert($0)
                adding = nil
            }, onPhoto: {
                adding = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { showingCameraPreview = true }
            }, start: start)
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
                Menu {
                    Button("Copy yesterday's meals", systemImage: "doc.on.doc") { copyYesterday() }
                        .disabled(yesterday.isEmpty)
                } label: {
                    Image(systemName: "ellipsis").frame(width: 32, height: 32).foregroundStyle(MonoColor.secondary)
                }
                .accessibilityLabel("More food log actions")
                Button("+ ADD FOOD") { adding = .search }
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .tracking(1)
                    .foregroundStyle(MonoColor.primary)
            }
            if today.isEmpty {
                Text("Nothing logged today. Tap + to record a meal.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(MonoSpacing.s12)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            } else {
                ForEach(today) { entry in
                    FoodLogRow(entry: entry, onDelete: { context.delete(entry) },
                               onLogAgain: { MealTools.copies(of: [entry], at: .now).forEach { context.insert($0) } },
                               onSaveMeal: { saveMeal(entry) })
                }
            }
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
