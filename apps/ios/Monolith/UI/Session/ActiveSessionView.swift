import DesignSystem
import SwiftData
import SwiftUI

/// Active Session logger (PRD F-07, C3): auto-persists snapshot across app kill/relaunch,
/// supports skip exercise, add set, edit completed set, and discard with confirmation.
struct ActiveSessionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var model: ActiveSessionModel
    let profile: Profile
    let onClose: () -> Void
    @State private var expandedExerciseId: UUID?
    @State private var restEnds: Date?
    @State private var restStartedAt: Date?
    @State private var accumulatedRestSeconds = 0
    /// Longest single rest this session (not saved across an app restart; only feeds the summary note).
    @State private var longestRestSeconds = 0
    @State private var swapIndex: Int?
    @State private var showPost = false
    @State private var results: [WorkoutFinisher.Result]?
    @State private var keyboardUp = false
    @State private var pendingRemoveIndex: Int? = nil
    @State private var removedExercise: ActiveSessionModel.RemovedExercise? = nil
    @State private var confirmDiscard = false
    /// Set once the workout is finished or discarded: the screen can stay alive under the summary, and
    /// re-saving it then left a phantom "in progress" workout that logged a second, hours-long copy (17 Dec).
    @State private var finished = false
    @State private var lastHeartRatePush = Date.distantPast
    @Query private var logs: [WorkoutLog]

    private var dayNumber: Int {
        if let week = ScheduleStore.shared.week(for: profile) { return week.isComplete ? 1 : week.done.count + 1 }
        return ActiveSessionMetrics.dayNumber(completedSessions: profile.completedSessions, daysPerWeek: profile.daysPerWeek)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    SessionTitleHeader(
                        label: model.label,
                        week: model.weekNumber,
                        day: dayNumber,
                        completedSets: model.completedSets,
                        totalSets: model.totalSets
                    )
                    WatchStartNotice()
                    RestAlertPermissionCard()
                    if model.mobility { MobilityCard() }
                    if let restEnds {
                        RestTimerBar(
                            restEnds: restEnds,
                            onAdd15s: {
                                let updated = restEnds.addingTimeInterval(15)
                                self.restEnds = updated
                                WorkoutReminders.shared.scheduleRestEnd(at: updated, exerciseName: activeExerciseName)
                                persistAndSync()
                            },
                            onSkip: { finishRest() }
                        )
                    }
                    blocksList
                }
                .padding(MonoSpacing.s16)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                SessionTelemetryStrip(startedAt: model.startedAt, restStartedAt: restStartedAt, restEnds: restEnds,
                                      liftingSeconds: SessionRhythm.liftingSeconds(model.rhythmDone),
                                      planShare: SessionRhythm.planShare(model.rhythmPlanned))
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // Hidden while typing so it never floats above the keyboard with a gap (owner, 16 Dec).
                if !keyboardUp {
                    VStack(spacing: MonoSpacing.s8) {
                        if let removed = removedExercise {
                            HStack {
                                Text("Removed \(ExerciseCatalog.exercise(removed.draft.exerciseId)?.name ?? removed.draft.exerciseId)")
                                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.textPrimary)
                                    .lineLimit(1)
                                Spacer()
                                Button("UNDO") {
                                    withAnimation { model.restoreExercise(removed); removedExercise = nil }
                                    persistAndSync()
                                }
                                .font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.primary)
                            }
                            .padding(.horizontal, MonoSpacing.s12).padding(.vertical, MonoSpacing.s8)
                            .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        }
                        PrimaryButton(title: "End workout →", enabled: model.completedSets > 0) { showPost = true }
                    }
                    .padding(MonoSpacing.s16)
                    .background(MonoColor.bgBase)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardUp = true }
            .onReceive(NotificationCenter.default.publisher(for: WorkoutCommand.notification)) { note in
                handleRemote(WorkoutCommand(rawValue: note.object as? String ?? ""))
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardUp = false }
            .monoScreen()
            .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("DISCARD") { confirmDiscard = true }.font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                }
            }
            .onAppear {
                WorkoutCommand.liveSessionActive = true
                HealthService.shared.startLiveHeartRate(since: model.startedAt)
                restoreAndStart()
            }
            .onDisappear {
                WorkoutCommand.liveSessionActive = false
                HealthService.shared.stopLiveHeartRate()
                WatchSessionBridge.shared.onHeartRate = nil
                WatchSessionBridge.shared.push(state: .idle)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .inactive || phase == .background { persistSnapshot() }
            }
            .confirmationDialog("Discard this workout? Logged sets won't be saved.", isPresented: $confirmDiscard,
                                titleVisibility: .visible) {
                Button("Discard workout", role: .destructive) {
                    finished = true
                    ActiveSessionStore.shared.clear()
                    WorkoutReminders.shared.cancelRestEnd()
                    WorkoutLiveActivityManager.end()
                    onClose()
                }
            }
            .confirmationDialog("Remove this exercise from today's session?", isPresented: Binding(get: { pendingRemoveIndex != nil }, set: { if !$0 { pendingRemoveIndex = nil } }), titleVisibility: .visible) {
                Button("Remove exercise", role: .destructive) {
                    if let idx = pendingRemoveIndex, let removed = model.removeExercise(at: idx) {
                        withAnimation { removedExercise = removed }
                        if expandedExerciseId == removed.draft.id {
                            expandedExerciseId = model.exercises.first { !$0.skipped }?.id ?? model.exercises.first?.id
                        }
                        persistAndSync()
                    }
                    pendingRemoveIndex = nil
                }
            }
            .sheet(item: Binding(get: { swapIndex.map { SwapTarget(index: $0) } }, set: { swapIndex = $0?.index })) { t in
                SwapSheet(draft: $model.exercises[t.index], owned: profile.ownedEquipment) {
                    swapIndex = nil
                    persistAndSync()
                }
            }
            .sheet(isPresented: $showPost) {
                let activeIds = model.exercises.filter { !$0.skipped }.map(\.exerciseId)
                PostCheckInView(exercises: activeIds, soreness: model.soreness) { answers in
                    showPost = false
                    finished = true
                    ActiveSessionStore.shared.clear()
                    WorkoutReminders.shared.cancelRestEnd()
                    WorkoutLiveActivityManager.end()
                    Task {
                        results = await WorkoutFinisher.finish(model: model, profile: profile, answers: answers)
                        WorkoutLiveActivityManager.syncHomeWidget(profile: profile)
                    }
                }
            }
            .fullScreenCover(isPresented: Binding(get: { results != nil }, set: { if !$0 { results = nil } })) {
                SummaryView(results: results ?? [], comparison: PlanComparison.report(for: model),
                            rhythm: model.rhythmReport(totalRest: accumulatedRestSeconds, longestRest: longestRestSeconds),
                            onDone: onClose)
            }
        }
    }

    private var blocksList: some View {
        ForEach(model.blockRuns) { run in
            VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                SessionBlockHeader(block: run.block, exercises: run.indices.map { model.exercises[$0] })
                ForEach(run.indices, id: \.self) { idx in
                    let id = model.exercises[idx].id
                    ExerciseCard(
                        draft: $model.exercises[idx], isExpanded: expandedExerciseId == id,
                        onToggleExpand: { expandedExerciseId = (expandedExerciseId == id) ? nil : id; persistAndSync() },
                        onSwap: { swapIndex = idx },
                        onToggleSkip: { model.toggleSkip(at: idx); advanceIfExerciseFinished(at: idx); persistAndSync() },
                        onAddSet: { model.addSet(at: idx); persistAndSync() },
                        onMutate: { persistAndSync() },
                        onSetDone: { b in advanceIfExerciseFinished(at: idx); startRest(for: b); persistAndSync() },
                        previousBest: SessionFeedback.bests(from: logs.flatMap(\.sets))[model.exercises[idx].exerciseId],
                        previousSessionE1rm: RpeSanityCheck.lastSessionE1rmKg(for: model.exercises[idx].exerciseId, in: logs),
                        units: model.units,
                        onDoNext: model.canMoveToNext(idx, after: expandedExerciseId)
                            ? { withAnimation { model.moveToNext(idx, after: expandedExerciseId) }; persistAndSync() } : nil,
                        onRemoveExercise: model.exercises.count > 1 ? { pendingRemoveIndex = idx } : nil
                    )
                }
            }
        }
    }
    private func restoreAndStart() {
        if accumulatedRestSeconds == 0 && model.initialAccumulatedRestSeconds > 0 {
            accumulatedRestSeconds = model.initialAccumulatedRestSeconds
        }
        if restEnds == nil, let savedEnd = model.initialRestEnds, savedEnd > .now { restEnds = savedEnd }
        if expandedExerciseId == nil {
            let match = model.initialExpandedOrder.flatMap { ord in model.exercises.first { $0.planned.order == ord } }
            expandedExerciseId = match?.id ?? model.exercises.first { !$0.skipped }?.id ?? model.exercises.first?.id
        }
        persistSnapshot()
        WatchSessionBridge.shared.onCompleteSetFromWatch = { handleWatchCompleteSet() }
        WatchSessionBridge.shared.onHeartRate = {
            // Often enough to be true, rarely enough for iOS's Live Activity budget.
            guard !finished, Date.now.timeIntervalSince(lastHeartRatePush) >= 15 else { return }
            lastHeartRatePush = .now
            WorkoutLiveActivityManager.update(
                state: WorkoutLiveActivityManager.makeState(from: model, expandedExerciseId: expandedExerciseId, restEnds: restEnds)
            )
        }
        WorkoutLiveActivityManager.start(
            sessionLabel: model.label,
            state: WorkoutLiveActivityManager.makeState(from: model, expandedExerciseId: expandedExerciseId, restEnds: restEnds)
        )
    }

    private var activeExerciseName: String { model.nextSetText(after: expandedExerciseId) }

    /// Live Activity buttons and watch Skip / End (owner, 16 Dec).
    private func handleRemote(_ command: WorkoutCommand?) {
        switch command {
        case .completeSet: handleWatchCompleteSet()
        case .skipExercise:
            guard let idx = model.exercises.firstIndex(where: { $0.id == expandedExerciseId }) else { return }
            model.toggleSkip(at: idx)
            advanceIfExerciseFinished(at: idx)
            persistAndSync()
        case .endWorkout: if model.completedSets > 0 { showPost = true }
        case nil: break
        }
    }

    private func handleWatchCompleteSet() {
        guard let block = WatchSessionBridge.completeNextSet(
            in: model, expandedExerciseId: expandedExerciseId,
            previousSessionE1rm: { RpeSanityCheck.lastSessionE1rmKg(for: $0, in: logs) }
        ) else { return }
        // Move on first, so the rest alert names the set that's actually next.
        if let idx = model.exercises.firstIndex(where: { $0.id == expandedExerciseId }) { advanceIfExerciseFinished(at: idx) }
        startRest(for: block)
        persistAndSync()
    }
    private func startRest(for block: Int) {
        finishRest()
        let now = Date()
        restStartedAt = now
        let ends = now.addingTimeInterval(ActiveSessionMetrics.restSeconds(forBlock: block))
        restEnds = ends
        WorkoutReminders.shared.scheduleRestEnd(at: ends, exerciseName: activeExerciseName)
    }

    private func finishRest() {
        if let start = restStartedAt {
            let rest = max(0, Int(Date().timeIntervalSince(start)))
            accumulatedRestSeconds += rest
            longestRestSeconds = max(longestRestSeconds, rest)
        }
        restStartedAt = nil
        restEnds = nil
        WorkoutReminders.shared.cancelRestEnd()
        persistAndSync()
    }

    private func persistSnapshot() {
        guard !finished else { return }
        ActiveSessionStore.shared.save(
            model.makeSnapshot(accumulatedRestSeconds: accumulatedRestSeconds, restEnds: restEnds, expandedExerciseId: expandedExerciseId)
        )
        WatchSessionBridge.shared.push(
            state: WatchSessionBridge.makeState(from: model, expandedExerciseId: expandedExerciseId, restEnds: restEnds)
        )
    }

    private func persistAndSync() {
        guard !finished else { return }
        persistSnapshot()
        WorkoutLiveActivityManager.update(
            state: WorkoutLiveActivityManager.makeState(from: model, expandedExerciseId: expandedExerciseId, restEnds: restEnds)
        )
    }

    private func advanceIfExerciseFinished(at idx: Int) {
        let ex = model.exercises[idx]
        guard ex.skipped || ex.sets.allSatisfy(\.done) else { return }
        if let next = model.exercises.first(where: { !$0.skipped && !$0.sets.allSatisfy(\.done) }) {
            expandedExerciseId = next.id
        }
    }
}

private struct SwapTarget: Identifiable { let index: Int; var id: Int { index } }
