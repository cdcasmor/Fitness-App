import DesignSystem
import SwiftData
import SwiftUI

/// Command Center (prototype): today's session with NSOD targets shown greyed (PRD F-07).
struct TodayView: View {
    @Bindable var profile: Profile
    @Query(sort: [SortDescriptor(\PlannedExercise.sessionIndex), SortDescriptor(\PlannedExercise.order)])
    private var planned: [PlannedExercise]
    @State private var showPreCheckIn = false
    @State private var session: ActiveSessionModel?

    private var sessionIndex: Int { profile.completedSessions % ProgramTemplate.sessions.count }
    private var today: [PlannedExercise] { planned.filter { $0.sessionIndex == sessionIndex } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                    MonoLabel(text: "WEEK \(profile.week) OF 6 · SESSION \(profile.completedSessions + 1)"
                              + (profile.week == 6 ? " · DELOAD" : ""), color: MonoColor.primary)
                    MonoHeading(text: ProgramTemplate.label(sessionIndex: sessionIndex), size: MonoTypeSize.display1)
                    ForEach([1, 2, 3], id: \.self) { block in
                        let items = today.filter { $0.block == block }
                        if !items.isEmpty {
                            MonoLabel(text: blockName(block))
                            ForEach(items) { TargetRow(item: $0) }
                        }
                    }
                }
                .padding(MonoSpacing.s24)
            }
            .safeAreaInset(edge: .bottom) {
                PrimaryButton(title: "Start workout") { showPreCheckIn = true }
                    .padding(MonoSpacing.s16).background(MonoColor.bgBase)
            }
            .monoScreen()
            .sheet(isPresented: $showPreCheckIn) {
                PreCheckInSheet { soreness, mobility in
                    showPreCheckIn = false
                    session = ActiveSessionModel(label: ProgramTemplate.label(sessionIndex: sessionIndex),
                                                 planned: today, soreness: soreness, mobility: mobility)
                }
                .presentationDetents([.large])
            }
            .fullScreenCover(item: $session) { model in
                ActiveSessionView(model: model, profile: profile) { session = nil }
            }
        }
    }

    private func blockName(_ b: Int) -> String {
        ["BLOCK 01 // HEAVY COMPOUND", "BLOCK 02 // ACCESSORY", "BLOCK 03 // FINISHER"][b - 1]
    }
}

struct TargetRow: View {
    let item: PlannedExercise
    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
            Text((item.exercise?.name ?? item.exerciseId).uppercased())
                .font(MonoFont.display(MonoTypeSize.title)).foregroundStyle(MonoColor.textPrimary)
            Text("\(item.sets) × \(item.repsTarget) @ \(item.loadKg > 0 ? Format.kg(item.loadKg) + " KG" : "— KG") · RPE \(Format.kg(item.rpeTarget))")
                .font(MonoFont.mono()).foregroundStyle(MonoColor.secondary)
            Text(item.reason).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.outlineGhost)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .monoCard()
    }
}
