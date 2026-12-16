import DesignSystem
import SwiftData
import SwiftUI

/// Swap options on the exercise screen. From a workout they are tappable: swap in this workout
/// only, or for the rest of the program. From the encyclopedia, tapping opens that exercise.
struct ExerciseSwapSection: View {
    let exercise: Exercise
    let planned: PlannedExercise?
    let owned: Set<Equipment>
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var pending: Exercise?

    var body: some View {
        let alts = SwapEstimator.alternatives(for: exercise, owned: owned)
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: planned == nil ? "Swap options" : "Swap this exercise", color: MonoColor.secondary)
            if alts.isEmpty {
                Text("No same-pattern swaps for your equipment.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }
            ForEach(alts) { alt in
                if planned != nil {
                    Button { pending = alt } label: {
                        swapRow(alt, icon: "arrow.triangle.2.circlepath", iconColor: MonoColor.primary)
                    }
                    .buttonStyle(.plain)
                } else {
                    NavigationLink { ExerciseDetailView(exercise: alt) } label: {
                        swapRow(alt, icon: "chevron.right", iconColor: MonoColor.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .confirmationDialog("Swap to \(pending?.name ?? "")?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                            titleVisibility: .visible) {
            Button("This workout only") { apply(permanent: false) }
            Button("Rest of the program") { apply(permanent: true) }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: {
            Text("Starting weight is estimated from your current load; adjust it on your first set.")
        }
    }

    private func swapRow(_ alt: Exercise, icon: String, iconColor: Color) -> some View {
        HStack {
            Text(alt.name).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
            Spacer()
            Text(alt.equipment.label.capitalized).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            Image(systemName: icon).font(.system(size: 12, weight: .semibold)).foregroundStyle(iconColor)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
    }

    private func apply(permanent: Bool) {
        guard let alt = pending, let p = planned else { return }
        let rows: [PlannedExercise]
        if permanent {
            let (week, session, order) = (p.weekNumber, p.sessionIndex, p.order)
            let predicate = #Predicate<PlannedExercise> { $0.weekNumber >= week && $0.sessionIndex == session && $0.order == order }
            rows = (try? context.fetch(FetchDescriptor(predicate: predicate))) ?? [p]
        } else {
            rows = [p]
        }
        for row in rows { ExerciseSwap.apply(to: row, newExercise: alt, from: exercise.equipment) }
        try? context.save()
        pending = nil
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

/// Pure swap of one planned slot: new exercise id + estimated load in the new equipment.
enum ExerciseSwap {
    static func apply(to row: PlannedExercise, newExercise: Exercise, from: Equipment) {
        row.loadKg = SwapEstimator.estimateLoad(row.loadKg, from: from, to: newExercise.equipment)
        row.exerciseId = newExercise.id
        row.syncPlannedSets()
    }
}
