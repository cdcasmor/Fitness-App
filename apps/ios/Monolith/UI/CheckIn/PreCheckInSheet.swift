import DesignSystem
import SwiftUI

/// Pre-workout check-in (F-32): soreness from last time; optional mobility set if very sore.
struct PreCheckInSheet: View {
    static let mobility = ["THORACIC ROTATIONS 2×8", "BAND PULL-APARTS 2×15", "DOORWAY PEC STRETCH 2×30S",
                           "HIP 90/90 SWITCHES 2×6"]
    let onStart: (Soreness, Bool) -> Void
    @State private var soreness: Soreness = .none
    @State private var addMobility = false

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            MonoLabel(text: "PRE-SESSION CHECK-IN", color: MonoColor.primary)
            MonoHeading(text: "How sore are you?")
            Text("From your last session of this type.").font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
            HStack(spacing: MonoSpacing.s8) {
                ForEach(Soreness.allCases, id: \.self) { s in
                    ChoiceTile(title: s.label, selected: soreness == s) { soreness = s }
                }
            }
            if soreness == .verySore {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    MonoLabel(text: "ADD A 6-MIN MOBILITY SET?", color: MonoColor.textPrimary)
                    ForEach(Self.mobility, id: \.self) {
                        Text($0).font(MonoFont.mono()).foregroundStyle(MonoColor.secondary)
                    }
                    HStack(spacing: MonoSpacing.s8) {
                        ChoiceTile(title: "ADD TO WORKOUT", selected: addMobility) { addMobility = true }
                        ChoiceTile(title: "SKIP", selected: !addMobility) { addMobility = false }
                    }
                }
                .monoCard()
            }
            MonoLabel(text: "Soreness adjusts sets next session, not today.")
            Spacer()
            PrimaryButton(title: "Start workout") { onStart(soreness, soreness == .verySore && addMobility) }
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
    }
}

struct PostCheckInAnswers {
    var difficulty: Difficulty?
    var pump: Pump?
    var jointPainExerciseId: String?
    var skipped: Bool { difficulty == nil }
}

/// Post-workout check-in (F-32): one overall rating; joint pain → which exercise.
struct PostCheckInView: View {
    let exercises: [String]
    let soreness: Soreness
    let onSave: (PostCheckInAnswers) -> Void
    @State private var answers = PostCheckInAnswers()
    @State private var pain = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoLabel(text: "SESSION RATING", color: MonoColor.primary)
                MonoHeading(text: "How was it?")
                MonoLabel(text: "DIFFICULTY")
                grid(Difficulty.allCases, label: \.label, selected: answers.difficulty) { answers.difficulty = $0 }
                MonoLabel(text: "PUMP")
                grid(Pump.allCases, label: \.label, selected: answers.pump) { answers.pump = $0 }
                MonoLabel(text: "JOINT PAIN?")
                HStack(spacing: MonoSpacing.s8) {
                    ChoiceTile(title: "NO", selected: !pain) { pain = false; answers.jointPainExerciseId = nil }
                    ChoiceTile(title: "YES", selected: pain) { pain = true }
                }
                if pain {
                    MonoLabel(text: "WHICH EXERCISE? (YOU'LL GET A SWAP NEXT TIME)")
                    ForEach(exercises, id: \.self) { id in
                        ChoiceTile(title: (ExerciseCatalog.exercise(id)?.name ?? id).uppercased(),
                                   selected: answers.jointPainExerciseId == id) { answers.jointPainExerciseId = id }
                    }
                }
                MonoLabel(text: "Sets adjust next session: 2–5 per exercise.")
                PrimaryButton(title: "Save & finish", enabled: answers.difficulty != nil) { onSave(answers) }
                SecondaryButton(title: "Skip check-in") { onSave(PostCheckInAnswers()) }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }

    private func grid<T: Hashable>(_ items: [T], label: KeyPath<T, String>, selected: T?,
                                   pick: @escaping (T) -> Void) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: MonoSpacing.s8) {
            ForEach(items, id: \.self) { i in
                ChoiceTile(title: i[keyPath: label], selected: selected == i) { pick(i) }
            }
        }
    }
}
