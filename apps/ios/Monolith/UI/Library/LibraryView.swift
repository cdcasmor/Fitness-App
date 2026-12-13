import DesignSystem
import SwiftUI
import UIKit

/// Library (F-06): your program's sessions and every exercise with cues.
struct LibraryView: View {
    @Bindable var profile: Profile
    @State private var tab = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoHeading(text: "Library", size: MonoTypeSize.display2)
                HStack(spacing: MonoSpacing.s8) {
                    ChoiceTile(title: "MY PROGRAM", selected: tab == 0) { tab = 0 }
                    ChoiceTile(title: "EXERCISES", selected: tab == 1) { tab = 1 }
                }
                if tab == 0 { program } else { exercises }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
    }

    private var program: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoLabel(text: "\(profile.goal.label) · 6-WEEK BLOCK · \(profile.daysPerWeek) DAYS", color: MonoColor.primary)
            ForEach(ProgramTemplate.sessions.indices, id: \.self) { i in
                NavigationLink { WorkoutDetailView(profile: profile, sessionIndex: i) } label: {
                    HStack {
                        Text(ProgramTemplate.sessions[i].label).font(MonoFont.display(MonoTypeSize.headline2))
                            .foregroundStyle(MonoColor.textPrimary)
                        Spacer()
                        MonoLabel(text: "\(ProgramTemplate.sessions[i].slots.count) EXERCISES")
                    }
                    .monoCard()
                }
            }
            ComingCard(title: "MORE PROTOCOLS", detail: "Conditioning, performance and restoration programs, plus Refine to adjust a plan in plain words.",
                       milestone: "M3–M7")
        }
    }

    private var exercises: some View {
        let groups = Dictionary(grouping: ExerciseCatalog.all, by: \.pattern)
        return VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            ForEach(groups.keys.sorted { $0.label < $1.label }, id: \.self) { pattern in
                MonoLabel(text: pattern.label, color: MonoColor.primary)
                ForEach(groups[pattern] ?? []) { ex in
                    NavigationLink { ExerciseDetailView(exercise: ex) } label: {
                        HStack {
                            Text(ex.name.uppercased()).font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
                            Spacer()
                            MonoLabel(text: ex.equipment.label)
                        }
                        .padding(MonoSpacing.s12).background(MonoColor.surface)
                    }
                }
            }
        }
    }
}

struct ExerciseDetailView: View {
    let exercise: Exercise
    var body: some View {
        let cue = ExerciseCues.cue(exercise.id)
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoLabel(text: "\(exercise.pattern.label) · \(exercise.equipment.label)", color: MonoColor.primary)
                MonoHeading(text: exercise.name)
                if let assetName = MediaAssets.exerciseThumbnail(forExerciseId: exercise.id),
                   UIImage(named: assetName) != nil {
                    Image(assetName)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .aspectRatio(1, contentMode: .fit)
                        .clipped()
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                } else {
                    ComingCard(title: "DEMO", detail: "Looping demo video.", milestone: "BETA")
                }
                if let cue {
                    MonoLabel(text: "SETUP")
                    Text(cue.setup).font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary)
                    MonoLabel(text: "CUES")
                    ForEach(cue.cues, id: \.self) { c in
                        Text("▸ \(c.uppercased())").font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
                    }
                    MonoLabel(text: "COMMON MISTAKE")
                    Text(cue.mistake).font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
                }
                MonoLabel(text: "SWAP OPTIONS")
                ForEach(SwapEstimator.alternatives(for: exercise, owned: Set(Equipment.allCases))) { alt in
                    Text("\(alt.name.uppercased()) · \(alt.equipment.label)").font(MonoFont.mono())
                        .foregroundStyle(MonoColor.secondary)
                }
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
    }
}
