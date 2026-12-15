import DesignSystem
import SwiftUI

struct PostCheckInAnswers {
    var difficulty: Difficulty?
    var pump: Pump?
    var jointPainExerciseId: String?
    var skipped: Bool { difficulty == nil }
}

/// Post-workout check-in (`post_workout_check_in_2`, F-32): difficulty, pump, joint-pain exercise picker.
struct PostCheckInView: View {
    let exercises: [String]
    let soreness: Soreness
    let onSave: (PostCheckInAnswers) -> Void
    @State private var answers = PostCheckInAnswers()
    @State private var pain = false

    private var suggestedSwapName: String? {
        guard let id = answers.jointPainExerciseId,
              let ex = ExerciseCatalog.exercise(id),
              let alt = SwapEstimator.alternatives(for: ex, owned: Set(Equipment.allCases)).first else { return nil }
        return alt.name.uppercased()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "Session check-in", color: MonoColor.primary)
                    MonoHeading(text: "Post-workout check-in", size: MonoTypeSize.display2)
                }

                MonoLabel(text: "DIFFICULTY", color: MonoColor.secondary)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: MonoSpacing.s8), GridItem(.flexible(), spacing: MonoSpacing.s8)], spacing: MonoSpacing.s8) {
                    ForEach(Difficulty.allCases, id: \.self) { level in
                        filledOption(level.label, active: answers.difficulty == level) { answers.difficulty = level }
                    }
                }

                MonoLabel(text: "PUMP", color: MonoColor.secondary)
                HStack(spacing: MonoSpacing.s8) {
                    ForEach(Pump.allCases, id: \.self) { level in
                        filledOption(level.label, active: answers.pump == level) { answers.pump = level }
                    }
                }

                MonoLabel(text: "JOINT PAIN?", color: MonoColor.secondary)
                HStack(spacing: MonoSpacing.s8) {
                    filledOption("NO", active: !pain) {
                        pain = false
                        answers.jointPainExerciseId = nil
                    }
                    filledOption("YES", active: pain) { pain = true }
                }

                if pain {
                    jointPainPicker
                }

                MonoLabel(text: "SETS ADJUST NEXT SESSION: 2–5 PER EXERCISE.", color: MonoColor.secondary)
                PrimaryButton(title: "Save & finish", enabled: answers.difficulty != nil) { onSave(answers) }
                Button { onSave(PostCheckInAnswers()) } label: {
                    Text("SKIP CHECK-IN")
                        .font(MonoFont.mono(MonoTypeSize.label1))
                        .tracking(1)
                        .foregroundStyle(MonoColor.secondary)
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.plain)
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }

    private var jointPainPicker: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            MonoLabel(text: "WHICH EXERCISE?", color: MonoColor.secondary)
            ForEach(exercises, id: \.self) { id in
                let active = answers.jointPainExerciseId == id
                Button { answers.jointPainExerciseId = id } label: {
                    HStack {
                        Text((ExerciseCatalog.exercise(id)?.name ?? id).uppercased())
                            .font(MonoFont.mono(MonoTypeSize.label1))
                            .foregroundStyle(active ? MonoColor.primary : MonoColor.textPrimary)
                        Spacer()
                        if active {
                            Image(systemName: "checkmark")
                                .font(.system(size: MonoTypeSize.label1, weight: .bold))
                                .foregroundStyle(MonoColor.primary)
                        }
                    }
                    .padding(MonoSpacing.s12)
                    .background(active ? MonoColor.surfaceHigh : MonoColor.surfaceLow)
                    .overlay(alignment: .leading) {
                        if active { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                    }
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }

            if let swapName = suggestedSwapName {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "SWAP NEXT TIME: \(swapName)", color: MonoColor.textPrimary)
                    Text("Flagged on your next prescription — tap Swap before set 1 to apply.")
                        .font(MonoFont.body(MonoTypeSize.label2))
                        .foregroundStyle(MonoColor.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(MonoSpacing.s12)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(alignment: .leading) { Rectangle().fill(MonoColor.primary).frame(width: 2) }
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private func filledOption(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(MonoFont.mono(MonoTypeSize.label1))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 46)
                .padding(.horizontal, MonoSpacing.s8)
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .background(active ? MonoColor.primary : MonoColor.surfaceLow)
                .overlay(Rectangle().stroke(active ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
