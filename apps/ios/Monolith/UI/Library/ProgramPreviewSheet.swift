import DesignSystem
import SwiftData
import SwiftUI

/// Shown after a program is created or replaced (Cesar, 16 Dec): the split, why this volume,
/// weekly sets per movement, and each session — with sets editable or exercises removable
/// before starting. Edits apply to that slot in every week.
struct ProgramPreviewSheet: View {
    @Bindable var profile: Profile
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    static let pendingKey = "monolith.programPreviewPending"

    /// A sheet can't open while another is closing; re-raise the flag once it has gone.
    static func reopenAfterSheetCloses() {
        UserDefaults.standard.set(false, forKey: pendingKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { UserDefaults.standard.set(true, forKey: pendingKey) }
    }

    private var weekRows: [PlannedExercise] { planned.filter { $0.weekNumber == profile.week } }

    private var summary: ProgramRationale.Summary {
        ProgramRationale.summary(
            rows: weekRows.compactMap { p in
                p.exercise.map { .init(sessionIndex: p.sessionIndex, order: p.order, name: $0.name, pattern: $0.pattern,
                                       sets: p.sets, repMin: p.repMin, repMax: p.repMax) }
            },
            labels: { ProgramTemplate.label(sessionIndex: $0) }, goal: profile.goal,
            experience: profile.experience, daysPerWeek: profile.daysPerWeek)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    Text(summary.split).font(MonoFont.display(MonoTypeSize.headline1)).foregroundStyle(MonoColor.textPrimary)
                    card("Why this program") {
                        ForEach(summary.reasons, id: \.self) { r in
                            Text("• " + r).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                        }
                    }
                    card("Hard sets per week") {
                        ForEach(summary.weeklySets, id: \.0) { name, sets in
                            HStack { Text(name); Spacer(); Text("\(sets)").foregroundStyle(MonoColor.primary) }
                                .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                        }
                    }
                    ForEach(summary.sessions, id: \.label) { session in
                        card(session.label) {
                            ForEach(session.rows, id: \.order) { row in rowEditor(row) }
                        }
                    }
                }
                .padding(MonoSpacing.s16)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryButton(title: "Start this program →") { finish() }
                    .padding(MonoSpacing.s16).background(MonoColor.bgBase)
            }
            .monoScreen()
            .navigationTitle("Your program")
            .navigationBarTitleDisplayMode(.inline)
        }
        .interactiveDismissDisabled()
    }

    private func rowEditor(_ row: ProgramRationale.Row) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.name).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                Text("\(row.sets) × \(row.repMin)–\(row.repMax)").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            Stepper("", value: Binding(get: { row.sets }, set: { setSets($0, row) }), in: 1...6).labelsHidden()
            Button { remove(row) } label: { Image(systemName: "minus.circle").foregroundStyle(MonoColor.secondary) }
                .buttonStyle(.plain).accessibilityLabel("Remove \(row.name)")
        }
    }

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            Text(title).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            content()
        }
        .padding(MonoSpacing.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private func slot(_ row: ProgramRationale.Row) -> [PlannedExercise] {
        planned.filter { $0.sessionIndex == row.sessionIndex && $0.order == row.order }
    }

    private func setSets(_ sets: Int, _ row: ProgramRationale.Row) {
        for p in slot(row) { p.sets = sets; p.syncPlannedSets() }
        try? context.save()
    }

    private func remove(_ row: ProgramRationale.Row) {
        for p in slot(row) { context.delete(p) }
        try? context.save()
    }

    private func finish() {
        UserDefaults.standard.set(false, forKey: Self.pendingKey)
        dismiss()
    }
}
