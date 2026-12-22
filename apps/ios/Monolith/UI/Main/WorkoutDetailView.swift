import DesignSystem
import SwiftData
import SwiftUI

/// Workout Details (F-06, W1–W3): hero image, stat strip, overview, objectives, equipment,
/// and NSOD-prescribed exercise blocks. Keeps the native iOS glass back button and Start CTA.
struct WorkoutDetailView: View {
    @Bindable var profile: Profile
    let sessionIndex: Int
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @State private var selectedHistoryExerciseId: String?
    @State private var selectedWeek: Int?
    @State private var showPreCheckIn = false
    @State private var session: ActiveSessionModel?
    @State private var confirmSkip = false
    @Environment(\.dismiss) private var dismiss
    private var count: Int { ProgramSchedule.count }
    private var isToday: Bool { ScheduleNav.today(completed: profile.completedSessions, count: count) == sessionIndex }

    private var activeWeek: Int { selectedWeek ?? profile.trainingWeek }
    private var items: [PlannedExercise] {
        let forWeek = planned.filter { $0.weekNumber == activeWeek && $0.sessionIndex == sessionIndex }
        if !forWeek.isEmpty { return forWeek }
        return planned.filter { $0.sessionIndex == sessionIndex }
    }
    private var label: String { ProgramSchedule.label(sessionIndex) }
    private var heroAssetName: String { MediaAssets.workoutHero(forSessionLabel: label) }

    private var summary: WorkoutEstimates.Summary {
        let specs = items.map {
            WorkoutEstimates.SlotSpec(block: $0.block, sets: $0.sets, rpeTarget: $0.rpeTarget, equipment: $0.exercise?.equipment)
        }
        return WorkoutEstimates.summary(sessionLabel: label, goal: profile.goal, week: profile.week, slots: specs)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                WorkoutHeroHeader(
                    heroAssetName: heroAssetName,
                    label: label,
                    goalTag: WorkoutEstimates.goalTag(for: profile.goal),
                    week: activeWeek
                )
                weekSelector
                ReadinessAdjustBanner(rule: readinessRule, score: HealthService.shared.result?.score, easing: easing)
                WorkoutStatStrip(summary: summary)
                WarmCoolSection(title: "Warm-up", minutes: 8, lines: CardioPlanner.warmUp(
                    firstExerciseName: items.first?.exercise?.name ?? "first lift", workingKg: items.first?.loadKg ?? 0))
                blocksSection
                WarmCoolSection(title: "Cool-down", minutes: 5, lines: CardioPlanner.coolDown)
                WorkoutBriefingSections(summary: summary)
                exerciseHistorySection
            }
            .padding(MonoSpacing.s16)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PrimaryButton(title: "Start workout →") { start() }
                .padding(MonoSpacing.s16)
                .background(MonoColor.bgBase)
        }
        .monoScreen()
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if isToday {
                        Button { confirmSkip = true } label: { Label("Skip today's workout", systemImage: "forward") }
                    } else {
                        Button { profile.completedSessions = ScheduleNav.jump(to: sessionIndex, completed: profile.completedSessions, count: count) } label: {
                            Label("Do this workout today", systemImage: "arrow.uturn.forward")
                        }
                    }
                } label: { Image(systemName: "ellipsis.circle").foregroundStyle(MonoColor.primary) }
                .accessibilityLabel("Workout options")
            }
        }
        .confirmationDialog("Skip \(label)?", isPresented: $confirmSkip, titleVisibility: .visible) {
            Button("Skip — move on to \(ProgramSchedule.label(sessionIndex + 1))") {
                ScheduleStore.shared.skip(profile: profile)
                dismiss()
            }
        } message: {
            Text("Nothing is logged for it. Missed a day instead? Just open the app and do this workout — the program waits for you.")
        }
        .sheet(isPresented: $showPreCheckIn) {
            PreCheckInSheet { soreness, mobility in
                showPreCheckIn = false
                begin(soreness: soreness, mobility: mobility)
            }
        }
        .fullScreenCover(item: $session) { model in
            ActiveSessionView(model: model, profile: profile) { session = nil }
        }
    }

    private var blocksSection: some View {
        let blockNames = ["Heavy compound", "Accessory", "Finisher"]
        return VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: "Workout blocks", color: MonoColor.secondary)
            ForEach([1, 2, 3], id: \.self) { block in
                let rows = items.filter { $0.block == block }
                if !rows.isEmpty {
                    let blockMin = WorkoutEstimates.blockDurationMinutes(
                        for: rows.map { .init(block: $0.block, sets: $0.sets, rpeTarget: $0.rpeTarget, equipment: $0.exercise?.equipment) }
                    )
                    HStack {
                        MonoLabel(text: blockNames[block - 1], color: MonoColor.primary)
                        Spacer()
                        MonoLabel(text: "\(blockMin) MIN", color: MonoColor.secondary)
                    }
                    ForEach(rows) { item in
                        NavigationLink {
                            if let ex = item.exercise { ExerciseDetailView(exercise: ex, planned: item, owned: profile.ownedEquipment) }
                        } label: {
                            TargetRow(item: item)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var exerciseHistorySection: some View {
        let activeId = selectedHistoryExerciseId ?? items.first?.exerciseId ?? ""
        let activeName = ExerciseCatalog.exercise(activeId)?.name ?? activeId
        let records = logs.map(HistoryMetrics.SessionRecord.init(log:))
        let history = HistoryMetrics.exerciseHistory(for: activeId, from: records)
        return VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: "Exercise history & PRs", color: MonoColor.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: MonoSpacing.s8) {
                    ForEach(items) { item in
                        let selected = item.exerciseId == activeId
                        Button { selectedHistoryExerciseId = item.exerciseId } label: {
                            Text((item.exercise?.name ?? item.exerciseId).uppercased())
                                .font(MonoFont.mono(MonoTypeSize.label3))
                                .foregroundStyle(selected ? MonoColor.onPrimary : MonoColor.secondary)
                                .padding(.horizontal, MonoSpacing.s12)
                                .padding(.vertical, MonoSpacing.s8)
                                .background(selected ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if !activeId.isEmpty {
                ExerciseHistoryCard(exerciseName: activeName, history: history)
            }
        }
    }

    private var weekSelector: some View {
        HStack(spacing: MonoSpacing.s8) {
            ForEach(1...ProgramTemplate.totalWeeks, id: \.self) { week in
                let isSelected = activeWeek == week
                Button { selectedWeek = week } label: {
                    // Every week is the same pill; the deload week is marked with a small icon, not a wider label.
                    HStack(spacing: 2) {
                        Text("W\(week)")
                        if week == ProgramTemplate.totalWeeks {
                            Image(systemName: "arrow.down.right").font(.system(size: 9, weight: .bold))
                        }
                    }
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(isSelected ? MonoColor.onPrimary : MonoColor.secondary)
                    .padding(.vertical, MonoSpacing.s8)
                    .frame(maxWidth: .infinity)
                    .background(isSelected ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
                    .accessibilityLabel(week == ProgramTemplate.totalWeeks ? "Week 6, deload" : "Week \(week)")
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// Lighter sessions after a long break (D-77); a deload week is already light.
    private var easing: Bool {
        (ScheduleStore.shared.week(for: profile)?.easeSessions ?? 0) > 0 && activeWeek != ProgramTemplate.totalWeeks
    }

    private var readinessRule: ReadinessAdjust.Rule {
        easing ? .deload : ReadinessAdjust.rule(for: HealthService.shared.result, deloadWeek: activeWeek == ProgramTemplate.totalWeeks)
    }

    private func start() {
        if profile.sorenessCheck { showPreCheckIn = true } else { begin(soreness: .none, mobility: false) }
    }

    private func begin(soreness: Soreness, mobility: Bool) {
        session = ActiveSessionModel(label: label, planned: items, soreness: soreness,
                                     mobility: mobility, weekNumber: activeWeek, sessionIndex: sessionIndex,
                                     readiness: readinessRule, units: profile.units)
        WatchWorkoutLauncher.start(.traditionalStrengthTraining)
    }
}
