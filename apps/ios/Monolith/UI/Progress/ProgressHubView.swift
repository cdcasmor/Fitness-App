import DesignSystem
import SwiftData
import SwiftUI

/// Progress tab (approved 18 Dec): "am I improving?" Home for body, weekly insights, nutrition consistency
/// and history, which used to be spread over Today and Nutrition. Strength, milestones and the monthly recap
/// slot in at the top as they ship. Sections only appear once they have something to show.
struct ProgressHubView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) var logs: [WorkoutLog]
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) var foodEntries: [FoodEntry]
    @State private var showManualLog = false
    @State private var showPhotoCheckIn = false
    @State private var showScanSheet = false

    private var weeklySnapshot: WeeklyInsightsMetrics.Snapshot {
        WeeklyInsightsMetrics.compute(profile: profile, logs: logs, foodEntries: foodEntries)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                TabHeader(label: "Week \(profile.week) of 6", title: "Progress", profile: profile)

                if let recap = monthlyRecap {
                    section("Your month")
                    MonthlyRecapCard(recap: recap)
                }

                let lifts = StrengthProgress.lifts(records: records, lookup: StrengthProgress.catalogLookup)
                if !lifts.isEmpty {
                    HStack {
                        section("Strength")
                        Spacer()
                        NavigationLink {
                            StrengthProgressView(lifts: lifts, prs: StrengthProgress.recentPRs(records: records, lookup: StrengthProgress.catalogLookup))
                        } label: { MonoLabel(text: "All lifts & PRs →", color: MonoColor.primary) }
                        .buttonStyle(.plain)
                    }
                    ForEach(lifts.prefix(3)) { lift in
                        NavigationLink {
                            ScrollView { ExerciseHistoryCard(exerciseName: lift.name, history: lift.history).padding(MonoSpacing.s16) }
                                .monoScreen().navigationTitle(lift.name).navigationBarTitleDisplayMode(.inline)
                        } label: { StrengthLiftRow(lift: lift) }
                        .buttonStyle(.plain)
                    }
                }

                let ms = Milestones.recentAndNext(milestones)
                if !ms.recent.isEmpty || ms.next != nil {
                    section("Milestones")
                    MilestonesSection(recent: ms.recent, next: ms.next)
                }

                section("Body")
                NavigationLink { BodyView(profile: profile) } label: {
                    BodyTrackerCard(ratePctBw: profile.weeklyRatePctBw)
                }
                .buttonStyle(.plain)

                if !logs.isEmpty {
                    section("This week")
                    NavigationLink { WeeklyInsightsView(snapshot: weeklySnapshot) } label: {
                        WeeklyInsightsCard(snapshot: weeklySnapshot)
                    }
                    .buttonStyle(.plain)
                }

                if !foodEntries.isEmpty {
                    section("Nutrition consistency")
                    NutritionConsistencySection(profile: profile, entries: foodEntries)
                }

                HStack {
                    section("Workouts")
                    Spacer()
                    if !logs.isEmpty {
                        NavigationLink { HistoryView() } label: { MonoLabel(text: "All history →", color: MonoColor.primary) }
                            .buttonStyle(.plain)
                    }
                }
                if logs.isEmpty {
                    Text("Your finished workouts appear here. Start today's session from Today or Train.")
                        .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                } else {
                    ForEach(logs.prefix(5)) { log in
                        NavigationLink { WorkoutLogDetailView(log: log) } label: { LogRow(log: log) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(MonoSpacing.s16)
            .padding(.bottom, MonoSpacing.s48)
            }
            checkInFab
        }
        .monoScreen()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showManualLog) {
            BodyLogSheet(entry: BodyLogEntry(date: .now, source: .manual)) { entry in
                BodyLogStore.shared.upsert(entry)
                Task { await AuthManager.shared.syncNow(in: context) }
            }
        }
        .fullScreenCover(isPresented: $showPhotoCheckIn) {
            BodyCompFlowView(week: profile.week, weightKg: profile.weightKg) { showPhotoCheckIn = false }
        }
        .sheet(isPresented: $showScanSheet) {
            ScanAnchorSheet { reading in
                let entry = BodyLogEntry(
                    date: reading.recordedAt,
                    weightKg: reading.weightKg,
                    bfPct: reading.rawBfPct,
                    source: .scan,
                    confidence: reading.confidence
                )
                BodyLogStore.shared.upsert(entry)
                Task { await AuthManager.shared.syncNow(in: context) }
            }
        }
    }

    private var checkInFab: some View {
        Menu {
            Button { showManualLog = true } label: { Label("Log weight & measurements", systemImage: "scalemass") }
            Button { showPhotoCheckIn = true } label: { Label("Photo AI estimate (±3–5%)", systemImage: "camera") }
            Button { showScanSheet = true } label: { Label("InBody / DEXA scan", systemImage: "doc.text.viewfinder") }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: MonoTypeSize.headline1, weight: .bold))
                .foregroundStyle(MonoColor.onPrimary)
                .frame(width: 56, height: 56)
                .background(MonoColor.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
        }
        .padding(MonoSpacing.s16)
        .accessibilityLabel("Add body check-in")
    }

    private func section(_ title: String) -> some View { MonoLabel(text: title, color: MonoColor.secondary) }
}

/// The 28-day calorie heatmap and streak (moved from Nutrition).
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
