import DesignSystem
import SwiftUI

/// Active Session logger (PRD F-07): set rows with load / reps / RPE, rest timer, swap, end workout.
struct ActiveSessionView: View {
    @Bindable var model: ActiveSessionModel
    let profile: Profile
    let onClose: () -> Void
    @State private var restEnds: Date?
    @State private var swapIndex: Int?
    @State private var showPost = false
    @State private var results: [WorkoutFinisher.Result]?
    @State private var confirmDiscard = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    header
                    if model.mobility { MobilityCard() }
                    ForEach(model.exercises.indices, id: \.self) { i in
                        ExerciseCard(draft: $model.exercises[i], onSwap: { swapIndex = i }) { block in
                            restEnds = Date().addingTimeInterval(restSeconds(block))
                        }
                    }
                }
                .padding(MonoSpacing.s16)
            }
            .safeAreaInset(edge: .bottom) {
                PrimaryButton(title: "End workout", enabled: model.completedSets > 0) { showPost = true }
                    .padding(MonoSpacing.s16).background(MonoColor.bgBase)
            }
            .monoScreen()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("DISCARD") { confirmDiscard = true }.font(MonoFont.mono()).foregroundStyle(MonoColor.secondary)
                }
            }
            .confirmationDialog("Discard this workout? Logged sets won't be saved.", isPresented: $confirmDiscard,
                                titleVisibility: .visible) {
                Button("Discard workout", role: .destructive, action: onClose)
            }
            .sheet(item: Binding(get: { swapIndex.map { SwapTarget(index: $0) } }, set: { swapIndex = $0?.index })) { t in
                SwapSheet(draft: $model.exercises[t.index], owned: profile.ownedEquipment) { swapIndex = nil }
            }
            .sheet(isPresented: $showPost) {
                PostCheckInView(exercises: model.exercises.map(\.exerciseId), soreness: model.soreness) { answers in
                    showPost = false
                    Task { results = await WorkoutFinisher.finish(model: model, profile: profile, answers: answers) }
                }
            }
            .fullScreenCover(isPresented: Binding(get: { results != nil }, set: { if !$0 { results = nil } })) {
                SummaryView(results: results ?? [], onDone: onClose)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            MonoLabel(text: "ACTIVE // \(model.completedSets) SETS LOGGED", color: MonoColor.primary)
            MonoHeading(text: model.label, size: MonoTypeSize.display2)
            if let restEnds {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let left = max(0, Int(restEnds.timeIntervalSince(ctx.date)))
                    MonoLabel(text: left > 0 ? String(format: "REST %d:%02d", left / 60, left % 60) : "REST DONE · GO",
                              color: left > 0 ? MonoColor.textPrimary : MonoColor.primary)
                }
            }
        }
    }

    /// Rest by block (PRD §4): heavy 3–5 min, accessory 60–90 s, finisher < 30 s.
    private func restSeconds(_ block: Int) -> TimeInterval { [180, 75, 30][max(0, min(2, block - 1))] }
}

private struct SwapTarget: Identifiable { let index: Int; var id: Int { index } }

struct MobilityCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "MOBILITY SET // 6 MIN", color: MonoColor.primary)
            ForEach(PreCheckInSheet.mobility, id: \.self) {
                Text($0).font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .monoCard()
    }
}
