import DesignSystem
import SwiftData
import SwiftUI
import UIKit

/// Workout Details: the session's exercises with NSOD targets; Start runs check-in → Active Session.
struct WorkoutDetailView: View {
    @Bindable var profile: Profile
    let sessionIndex: Int
    @Query(sort: [SortDescriptor(\PlannedExercise.order)]) private var planned: [PlannedExercise]
    @State private var showPreCheckIn = false
    @State private var session: ActiveSessionModel?

    private var items: [PlannedExercise] { planned.filter { $0.sessionIndex == sessionIndex } }
    private var label: String { ProgramTemplate.label(sessionIndex: sessionIndex) }
    private var heroAssetName: String { MediaAssets.workoutHero(forSessionLabel: label) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                if UIImage(named: heroAssetName) != nil {
                    ZStack(alignment: .bottomLeading) {
                        Image(heroAssetName)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity, minHeight: 240, maxHeight: 280)
                            .clipped()
                        LinearGradient(
                            colors: [.clear, MonoColor.bgBase],
                            startPoint: .center,
                            endPoint: .bottom
                        )
                        VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                            MonoLabel(text: "WEEK \(profile.week) · \(profile.goal.label)", color: MonoColor.primary)
                            MonoHeading(text: label, size: MonoTypeSize.display1)
                        }
                        .padding(MonoSpacing.s16)
                    }
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                } else {
                    MonoLabel(text: "WEEK \(profile.week) · \(profile.goal.label)", color: MonoColor.primary)
                    MonoHeading(text: label, size: MonoTypeSize.display1)
                }
                ForEach([1, 2, 3], id: \.self) { block in
                    let rows = items.filter { $0.block == block }
                    if !rows.isEmpty {
                        MonoLabel(text: ["BLOCK 01 // HEAVY COMPOUND", "BLOCK 02 // ACCESSORY", "BLOCK 03 // FINISHER"][block - 1])
                        ForEach(rows) { item in
                            NavigationLink {
                                if let ex = item.exercise { ExerciseDetailView(exercise: ex) }
                            } label: { TargetRow(item: item) }
                        }
                    }
                }
            }
            .padding(MonoSpacing.s16)
        }
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Start workout") { start() }
                .padding(MonoSpacing.s16).background(MonoColor.bgBase)
        }
        .monoScreen()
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

    private func start() {
        if profile.sorenessCheck { showPreCheckIn = true } else { begin(soreness: .none, mobility: false) }
    }

    private func begin(soreness: Soreness, mobility: Bool) {
        session = ActiveSessionModel(label: label, planned: items, soreness: soreness, mobility: mobility)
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
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .monoCard()
    }
}
