import DesignSystem
import SwiftData
import SwiftUI

/// Shown after a program is created or replaced (tester request, 16 Dec): the split, why it fits,
/// weekly sets per movement, and each session — with sets editable or exercises removable
/// before starting. Edits apply to that slot in every week. It can always be closed (owner, 23 Dec): Close,
/// a swipe down and the main button all do the same, and it doesn't come back.
struct ProgramPreviewSheet: View {
    @Bindable var profile: Profile
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @Query(sort: [SortDescriptor(\TrainingProgram.createdAt, order: .reverse)]) private var programs: [TrainingProgram]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var removing: ProgramRationale.Row?

    static let pendingKey = "monolith.programPreviewPending"

    /// A sheet can't open while another is closing; re-raise the flag once it has gone.
    static func reopenAfterSheetCloses() {
        UserDefaults.standard.set(false, forKey: pendingKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { UserDefaults.standard.set(true, forKey: pendingKey) }
    }

    private var summary: ProgramRationale.Summary {
        ProgramRationale.summary(planned: planned, profile: profile, program: programs.first)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    ProgramSummaryCards(summary: summary, goal: profile.goal)
                    ForEach(summary.sessions, id: \.label) { session in
                        ProgramCard(title: session.label) {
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
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { finish() } } }
            .confirmationDialog("Remove \(removing?.name ?? "this exercise") from every week?",
                                isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                                titleVisibility: .visible) {
                Button("Remove exercise", role: .destructive) {
                    if let removing { remove(removing) }
                    removing = nil
                }
            }
        }
    }

    private func rowEditor(_ row: ProgramRationale.Row) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.name).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.textPrimary)
                Text("\(row.sets) × \(row.repMin)–\(row.repMax)").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            Spacer()
            Stepper("", value: Binding(get: { row.sets }, set: { setSets($0, row) }), in: 1...6).labelsHidden()
            Button { removing = row } label: { Image(systemName: "minus.circle").foregroundStyle(MonoColor.secondary) }
                .buttonStyle(.plain).accessibilityLabel("Remove \(row.name)")
        }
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
