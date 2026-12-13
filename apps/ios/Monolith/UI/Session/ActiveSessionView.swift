import DesignSystem
import SwiftUI

/// Active Session logger (PRD F-07, A1–A3): telemetry strip, block headers with durations,
/// expandable Stitch exercise cards, inline rest timer, swap, check-in, and summary flow.
struct ActiveSessionView: View {
    @Bindable var model: ActiveSessionModel
    let profile: Profile
    let onClose: () -> Void
    @State private var expandedExerciseId: UUID?
    @State private var restEnds: Date?
    @State private var restStartedAt: Date?
    @State private var accumulatedRestSeconds = 0
    @State private var swapIndex: Int?
    @State private var showPost = false
    @State private var results: [WorkoutFinisher.Result]?
    @State private var confirmDiscard = false

    private var totalSets: Int { model.exercises.reduce(0) { $0 + $1.sets.count } }
    private var dayNumber: Int {
        ActiveSessionMetrics.dayNumber(completedSessions: profile.completedSessions, daysPerWeek: profile.daysPerWeek)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    SessionTitleHeader(
                        label: model.label,
                        week: profile.week,
                        day: dayNumber,
                        completedSets: model.completedSets,
                        totalSets: totalSets
                    )
                    if model.mobility { MobilityCard() }
                    if let restEnds {
                        RestTimerBar(
                            restEnds: restEnds,
                            onAdd15s: {
                                self.restEnds = restEnds.addingTimeInterval(15)
                                syncLiveActivity()
                            },
                            onSkip: { finishRest() }
                        )
                    }
                    blocksList
                }
                .padding(MonoSpacing.s16)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                SessionTelemetryStrip(startedAt: model.startedAt, restSecondsAccumulated: accumulatedRestSeconds)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    Rectangle().fill(MonoColor.surfaceHighest).frame(height: 1)
                    PrimaryButton(title: "End workout →", enabled: model.completedSets > 0) { showPost = true }
                        .padding(MonoSpacing.s16)
                        .background(MonoColor.bgBase)
                }
            }
            .monoScreen()
            .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("DISCARD") { confirmDiscard = true }
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.secondary)
                }
            }
            .onAppear {
                if expandedExerciseId == nil { expandedExerciseId = model.exercises.first?.id }
                WorkoutLiveActivityManager.start(
                    sessionLabel: model.label,
                    state: WorkoutLiveActivityManager.makeState(
                        from: model,
                        expandedExerciseId: expandedExerciseId,
                        restEnds: restEnds
                    )
                )
            }
            .onDisappear { WorkoutLiveActivityManager.end() }
            .confirmationDialog("Discard this workout? Logged sets won't be saved.", isPresented: $confirmDiscard,
                                titleVisibility: .visible) {
                Button("Discard workout", role: .destructive) {
                    WorkoutLiveActivityManager.end()
                    onClose()
                }
            }
            .sheet(item: Binding(get: { swapIndex.map { SwapTarget(index: $0) } }, set: { swapIndex = $0?.index })) { t in
                SwapSheet(draft: $model.exercises[t.index], owned: profile.ownedEquipment) { swapIndex = nil }
            }
            .sheet(isPresented: $showPost) {
                PostCheckInView(exercises: model.exercises.map(\.exerciseId), soreness: model.soreness) { answers in
                    showPost = false
                    WorkoutLiveActivityManager.end()
                    Task {
                        results = await WorkoutFinisher.finish(model: model, profile: profile, answers: answers)
                        WorkoutLiveActivityManager.syncHomeWidget(profile: profile)
                    }
                }
            }
            .fullScreenCover(isPresented: Binding(get: { results != nil }, set: { if !$0 { results = nil } })) {
                SummaryView(results: results ?? [], onDone: onClose)
            }
        }
    }

    private var blocksList: some View {
        ForEach([1, 2, 3], id: \.self) { block in
            let indices = model.exercises.indices.filter { model.exercises[$0].planned.block == block }
            if !indices.isEmpty {
                let blockSpecs = indices.map { idx in
                    let p = model.exercises[idx].planned
                    return WorkoutEstimates.SlotSpec(
                        block: p.block,
                        sets: model.exercises[idx].sets.count,
                        rpeTarget: p.rpeTarget,
                        equipment: p.exercise?.equipment
                    )
                }
                let blockMin = WorkoutEstimates.blockDurationMinutes(for: blockSpecs)
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    HStack {
                        MonoLabel(text: ActiveSessionMetrics.blockTitle(for: block), color: MonoColor.secondary)
                        Spacer()
                        MonoLabel(text: "\(blockMin) MIN", color: MonoColor.primary)
                    }
                    ForEach(indices, id: \.self) { idx in
                        let id = model.exercises[idx].id
                        ExerciseCard(
                            draft: $model.exercises[idx],
                            isExpanded: expandedExerciseId == id,
                            onToggleExpand: {
                                expandedExerciseId = (expandedExerciseId == id) ? nil : id
                                syncLiveActivity()
                            },
                            onSwap: { swapIndex = idx }
                        ) { completedBlock in
                            startRest(for: completedBlock)
                            advanceIfExerciseFinished(at: idx)
                            syncLiveActivity()
                        }
                    }
                }
            }
        }
    }

    private func startRest(for block: Int) {
        finishRest()
        let now = Date()
        restStartedAt = now
        restEnds = now.addingTimeInterval(ActiveSessionMetrics.restSeconds(forBlock: block))
    }

    private func finishRest() {
        if let start = restStartedAt {
            accumulatedRestSeconds += max(0, Int(Date().timeIntervalSince(start)))
        }
        restStartedAt = nil
        restEnds = nil
        syncLiveActivity()
    }

    private func syncLiveActivity() {
        WorkoutLiveActivityManager.update(
            state: WorkoutLiveActivityManager.makeState(
                from: model,
                expandedExerciseId: expandedExerciseId,
                restEnds: restEnds
            )
        )
    }

    private func advanceIfExerciseFinished(at idx: Int) {
        guard model.exercises[idx].sets.allSatisfy(\.done) else { return }
        if let next = model.exercises.first(where: { !$0.sets.allSatisfy(\.done) }) {
            expandedExerciseId = next.id
        }
    }
}

private struct SwapTarget: Identifiable { let index: Int; var id: Int { index } }
