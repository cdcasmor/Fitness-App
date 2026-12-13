import DesignSystem
import SwiftUI

/// Single set logging row matching Stitch `active_session`.
/// Completed sets remain directly editable for load, reps, and RPE and notify `onMutate` on edits.
struct SetRow: View {
    let index: Int
    @Binding var set: ActiveSessionModel.SetDraft
    let isActive: Bool
    let onDone: () -> Void
    let onMutate: () -> Void

    var body: some View {
        HStack(spacing: MonoSpacing.s4) {
            Text(ActiveSessionMetrics.setNumber(index))
                .font(MonoFont.mono(MonoTypeSize.label1))
                .foregroundStyle(set.done ? MonoColor.onPrimary : (isActive ? MonoColor.primary : MonoColor.secondary))
                .frame(maxWidth: .infinity)

            numericField($set.load, pad: .decimalPad)
            numericField($set.reps, pad: .numberPad)

            Menu {
                ForEach(Array(stride(from: 6.0, through: 10.0, by: 0.5)), id: \.self) { v in
                    Button(Format.kg(v)) {
                        set.rpe = v
                        onMutate()
                    }
                }
            } label: {
                Text(Format.kg(set.rpe))
                    .font(MonoFont.mono(MonoTypeSize.label1))
                    .foregroundStyle(set.done ? MonoColor.onPrimary : MonoColor.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .background(set.done ? MonoColor.primary : MonoColor.surfaceLow)
            }

            Button {
                set.done.toggle()
                onMutate()
                if set.done { onDone() }
            } label: {
                Image(systemName: set.done ? "checkmark.square.fill" : "square")
                    .font(.system(size: MonoTypeSize.headline2, weight: .semibold))
                    .foregroundStyle(set.done ? MonoColor.onPrimary : (isActive ? MonoColor.primary : MonoColor.outlineGhost))
                    .frame(maxWidth: .infinity, minHeight: 38)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(set.done ? "Set complete" : "Complete set")
        }
        .padding(.vertical, MonoSpacing.s4)
        .padding(.horizontal, MonoSpacing.s4)
        .background(set.done ? MonoColor.primary : (isActive ? MonoColor.surfaceHigh : MonoColor.surfaceLow))
        .overlay(alignment: .bottom) {
            if isActive && !set.done {
                Rectangle().fill(MonoColor.primary).frame(height: 2)
            }
        }
    }

    private func numericField(_ text: Binding<String>, pad: UIKeyboardType) -> some View {
        TextField("—", text: text)
            .keyboardType(pad)
            .multilineTextAlignment(.center)
            .font(MonoFont.mono(MonoTypeSize.label1))
            .foregroundStyle(set.done ? MonoColor.onPrimary : MonoColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(set.done ? MonoColor.primary : MonoColor.surfaceLow)
            .onChange(of: text.wrappedValue) { _, _ in onMutate() }
    }
}
