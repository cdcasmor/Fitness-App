import DesignSystem
import SwiftData
import SwiftUI

/// Workout history archive list (reachable from Profile and Command Center).
struct HistoryView: View {
    @Query(sort: \WorkoutLog.endedAt, order: .reverse) private var logs: [WorkoutLog]
    @Environment(\.modelContext) private var context
    @State private var pendingDelete: WorkoutLog?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoLabel(text: "Workout archive", color: MonoColor.primary)
                MonoHeading(text: "History", size: MonoTypeSize.display2)
                if logs.isEmpty {
                    Text("No workouts logged yet.")
                        .font(MonoFont.body())
                        .foregroundStyle(MonoColor.secondary)
                }
                ForEach(logs) { log in
                    NavigationLink { WorkoutLogDetailView(log: log) } label: { LogRow(log: log) }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Delete workout", systemImage: "trash", role: .destructive) { pendingDelete = log }
                        }
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .confirmationDialog("Delete this workout? It can't be undone.",
                            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
                            titleVisibility: .visible) {
            Button("Delete workout", role: .destructive) {
                if let log = pendingDelete { context.delete(log); try? context.save() }
                pendingDelete = nil
            }
        }
        .toolbarBackground(MonoColor.bgBase, for: .navigationBar)
    }
}
