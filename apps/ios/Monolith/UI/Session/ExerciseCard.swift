import DesignSystem
import UIKit
import SwiftUI

struct ExerciseCard: View {
    @Binding var draft: ActiveSessionModel.ExerciseDraft
    let onSwap: () -> Void
    let onSetDone: (Int) -> Void

    var body: some View {
        let ex = ExerciseCatalog.exercise(draft.exerciseId)
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    Text((ex?.name ?? draft.exerciseId).uppercased())
                        .font(MonoFont.display(MonoTypeSize.title)).foregroundStyle(MonoColor.textPrimary)
                    MonoLabel(text: "TARGET \(draft.planned.repMin)–\(draft.planned.repMax) REPS · RPE \(Format.kg(draft.planned.rpeTarget))")
                }
                Spacer()
                Button(action: onSwap) {
                    Image(systemName: "arrow.triangle.2.circlepath").foregroundStyle(MonoColor.primary)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Swap exercise")
            }
            HStack {
                ForEach(["SET", "KG", "REPS", "RPE", ""], id: \.self) {
                    MonoLabel(text: $0).frame(maxWidth: .infinity)
                }
            }
            ForEach(draft.sets.indices, id: \.self) { i in
                SetRow(index: i, set: $draft.sets[i]) { onSetDone(draft.planned.block) }
            }
        }
        .monoCard()
    }
}

struct SetRow: View {
    let index: Int
    @Binding var set: ActiveSessionModel.SetDraft
    let onDone: () -> Void

    var body: some View {
        HStack(spacing: MonoSpacing.s4) {
            Text("\(index + 1)").font(MonoFont.mono()).foregroundStyle(MonoColor.secondary)
                .frame(maxWidth: .infinity)
            field($set.load, pad: .decimalPad)
            field($set.reps, pad: .numberPad)
            Menu {
                ForEach(Array(stride(from: 6.0, through: 10.0, by: 0.5)), id: \.self) { v in
                    Button(Format.kg(v)) { set.rpe = v }
                }
            } label: {
                Text(Format.kg(set.rpe)).font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 40).background(MonoColor.surfaceLow)
            }
            Button {
                set.done.toggle()
                if set.done { onDone() }
            } label: {
                Image(systemName: set.done ? "checkmark.square.fill" : "square")
                    .foregroundStyle(set.done ? MonoColor.primary : MonoColor.outlineGhost)
                    .frame(maxWidth: .infinity, minHeight: 40)
            }
            .accessibilityLabel(set.done ? "Set complete" : "Complete set")
        }
        .background(set.done ? MonoColor.surfaceHigh : Color.clear)
    }

    private func field(_ text: Binding<String>, pad: UIKeyboardType) -> some View {
        TextField("—", text: text)
            .keyboardType(pad).multilineTextAlignment(.center)
            .font(MonoFont.mono(MonoTypeSize.body)).foregroundStyle(MonoColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 40).background(MonoColor.surfaceLow)
    }
}
