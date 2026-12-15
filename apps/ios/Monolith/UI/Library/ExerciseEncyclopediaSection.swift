import DesignSystem
import SwiftData
import SwiftUI

/// Library "Exercises" tab = exercise encyclopedia: every movement, filterable by equipment and
/// movement pattern, with your best lift. Tap → how-to, history, swap or add to today's workout.
struct ExerciseEncyclopediaSection: View {
    let query: String
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @State private var equipment: Equipment?
    @State private var pattern: Pattern?

    var body: some View {
        let list = ExerciseEncyclopedia.filter(ExerciseCatalog.all, equipment: equipment, pattern: pattern, query: query)
        let bests = ExerciseEncyclopedia.bests(logs.map(HistoryMetrics.SessionRecord.init(log:)))
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            chips(Equipment.allCases, selected: $equipment) { $0.label }
            chips(Array(Set(ExerciseCatalog.all.map(\.pattern))).sorted { $0.label < $1.label }, selected: $pattern) {
                $0.label.capitalized
            }
            Text("\(list.count) exercises").font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            if list.isEmpty {
                Text("Nothing matches. Clear a filter or the search.")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }
            ForEach(list) { ex in
                NavigationLink { ExerciseDetailView(exercise: ex) } label: { row(ex, best: bests[ex.id] ?? 0) }
                    .buttonStyle(.plain)
            }
        }
    }

    private func row(_ ex: Exercise, best: Double) -> some View {
        HStack(spacing: MonoSpacing.s12) {
            squareThumb(assetName: MediaAssets.exerciseThumbnail(forExerciseId: ex.id),
                        fallbackBadge: LibraryCatalog.equipmentBadge(for: ex.equipment))
            VStack(alignment: .leading, spacing: 2) {
                Text(ex.name).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                Text("\(ex.pattern.label.capitalized) · \(ex.equipment.label)")
                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            Spacer(minLength: 0)
            if best > 0 {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(Format.kg(best)) kg").font(MonoFont.number(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary)
                    Text("est. 1RM").font(MonoFont.body(MonoTypeSize.label3)).foregroundStyle(MonoColor.secondary)
                }
            }
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(MonoColor.secondary)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func chips<T: Hashable>(_ items: [T], selected: Binding<T?>, label: @escaping (T) -> String) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: MonoSpacing.s8) {
                chip("All", active: selected.wrappedValue == nil) { selected.wrappedValue = nil }
                ForEach(items, id: \.self) { item in
                    chip(label(item), active: selected.wrappedValue == item) {
                        selected.wrappedValue = selected.wrappedValue == item ? nil : item
                    }
                }
            }
        }
    }

    private func chip(_ text: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(MonoFont.body(MonoTypeSize.label2))
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                .padding(.horizontal, MonoSpacing.s12).padding(.vertical, MonoSpacing.s8)
                .background(active ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// "Add to today's workout" on the exercise screen (encyclopedia entry point).
struct AddToTodayButton: View {
    let exercise: Exercise
    @Query private var profiles: [Profile]
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @Environment(\.modelContext) private var context
    @State private var added = false

    var body: some View {
        if let profile = profiles.first {
            let session = profile.completedSessions % ProgramTemplate.sessions.count
            let today = planned.filter { $0.weekNumber == profile.week && $0.sessionIndex == session }
            let already = today.contains { $0.exerciseId == exercise.id }
            SecondaryButton(title: already || added ? "In today's workout ✓" : "Add to today's workout") {
                let slot = ExerciseEncyclopedia.slotForToday(existingOrders: today.map(\.order), existingBlocks: today.map(\.block))
                let row = PlannedExercise(weekNumber: profile.week, sessionIndex: session, order: slot.order, block: slot.block,
                                          exerciseId: exercise.id, sets: slot.sets, repMin: slot.repMin, repMax: slot.repMax,
                                          rpeTarget: slot.rpe)
                context.insert(row)
                try? context.save()
                added = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            .disabled(already || added)
        }
    }
}
