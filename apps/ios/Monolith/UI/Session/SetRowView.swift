import DesignSystem
import SwiftUI

/// U7b: swipe distance (pt) needed to trigger complete / remove.
enum SwipeRules { static let threshold: CGFloat = 80 }

/// Single set logging row matching Stitch `active_session`.
/// Completed sets remain directly editable for load, reps, and RPE and notify `onMutate` on edits.
struct SetRow: View {
    let index: Int
    @Binding var set: ActiveSessionModel.SetDraft
    let isActive: Bool
    let onDone: () -> Void
    let onMutate: () -> Void
    var onRemove: (() -> Void)? = nil
    /// Called when the user (not autofill) changes this set's weight.
    var onLoadEdited: (() -> Void)? = nil
    @State private var dragX: CGFloat = 0
    @FocusState private var focus: Field?
    @State private var rpeText = ""

    private enum Field { case load, reps, rpe }

    var body: some View {
        ZStack {
            swipeBackground
            rowContent
                .offset(x: dragX)
                .simultaneousGesture(swipe)
        }
        .clipped()
    }

    /// U7b: swipe right to complete, swipe left to remove the set.
    private var swipe: some Gesture {
        DragGesture(minimumDistance: 24)
            .onChanged { v in
                guard abs(v.translation.width) > abs(v.translation.height) else { return }
                dragX = max(-120, min(120, v.translation.width))
            }
            .onEnded { v in
                let w = v.translation.width
                if w > SwipeRules.threshold, !set.done {
                    set.done = true
                    onMutate()
                    onDone()
                } else if w < -SwipeRules.threshold, let onRemove {
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                    onRemove()
                }
                withAnimation(.spring(duration: 0.25)) { dragX = 0 }
            }
    }

    private var swipeBackground: some View {
        HStack {
            Label("DONE", systemImage: "checkmark").opacity(dragX > 0 ? 1 : 0)
            Spacer()
            Label("REMOVE", systemImage: "trash").opacity(dragX < 0 && onRemove != nil ? 1 : 0)
        }
        .font(MonoFont.mono(MonoTypeSize.label1))
        .foregroundStyle(MonoColor.onPrimary)
        .padding(.horizontal, MonoSpacing.s12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(dragX >= 0 ? MonoColor.primary : Color.red.opacity(0.85))
    }

    private var rowContent: some View {
        HStack(spacing: MonoSpacing.s4) {
            Text(ActiveSessionMetrics.setNumber(index))
                .font(MonoFont.mono(MonoTypeSize.label1))
                .foregroundStyle(set.done ? MonoColor.onPrimary : (isActive ? MonoColor.primary : MonoColor.secondary))
                .frame(maxWidth: .infinity)

            numericField($set.load, pad: .decimalPad, field: .load)
            numericField($set.reps, pad: .numberPad, field: .reps)
            numericField($rpeText, pad: .decimalPad, field: .rpe)
                .onAppear { rpeText = Format.kg(set.rpe) }
                .onChange(of: set.rpe) { _, v in if focus != .rpe { rpeText = Format.kg(v) } }
                .onChange(of: rpeText) { _, t in
                    if let v = Double(t.replacingOccurrences(of: ",", with: ".")), (1...10).contains(v) { set.rpe = v }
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
        .background(set.done ? MonoColor.primary : (isActive ? MonoColor.surfaceHigh : MonoColor.surfaceLow), in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
        .overlay(alignment: .bottom) {
            if isActive && !set.done {
                Rectangle().fill(MonoColor.primary).frame(height: 2)
            }
        }
    }

    private func numericField(_ text: Binding<String>, pad: UIKeyboardType, field: Field) -> some View {
        TextField("—", text: text)
            .keyboardType(pad)
            .focused($focus, equals: field)
            .accessibilityIdentifier("set\(index)-\(field)")
            .multilineTextAlignment(.center)
            .font(MonoFont.mono(MonoTypeSize.label1))
            .foregroundStyle(set.done ? MonoColor.onPrimary : MonoColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(set.done ? MonoColor.primary : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
            .onChange(of: text.wrappedValue) { _, _ in
                guard focus == field else { return }
                set.touched = true
                if field == .load { onLoadEdited?() }
                onMutate()
            }
    }
}
