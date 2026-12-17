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
    /// Called when a finished set's weight, reps or RPE is corrected: later sets are re-suggested.
    var onDoneSetEdited: (() -> Void)? = nil
    @State private var dragX: CGFloat = 0
    @FocusState private var focus: Field?
    @State private var rpeText = ""
    /// Value a field had before it was tapped; shown faintly and restored if nothing new is typed.
    @State private var ghost: [Field: String] = [:]

    private enum Field {
        case load, reps, rpe
        var entryKind: NumericEntry.Kind { self == .load ? .load : (self == .reps ? .reps : .rpe) }
    }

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
                    restoreClearedField()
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
        .background(dragX >= 0 ? MonoColor.primary : Color.red.opacity(0.85),
                    in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
        .opacity(dragX == 0 ? 0 : 1) // was always drawn: its square corners showed as a lime border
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
                    if let v = NumericEntry.rpeValue(t) { set.rpe = v }
                }

            Button {
                restoreClearedField()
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
        .overlay(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous)
            .stroke(isActive && !set.done ? MonoColor.primary : Color.clear, lineWidth: 1.5)) // current set only
    }

    /// Completing a set while a box is still cleared from a tap keeps its old value instead of saving it empty.
    private func restoreClearedField() {
        guard let field = focus, let previous = ghost[field] else { return }
        switch field {
        case .load: if set.load.isEmpty { set.load = previous }
        case .reps: if set.reps.isEmpty { set.reps = previous }
        case .rpe: if rpeText.isEmpty { rpeText = previous }
        }
        ghost[field] = nil
        focus = nil
    }

    private func numericField(_ text: Binding<String>, pad: UIKeyboardType, field: Field) -> some View {
        TextField(ghost[field] ?? "—", text: text)
            .keyboardType(pad)
            .focused($focus, equals: field)
            .accessibilityIdentifier("set\(index)-\(field)")
            .multilineTextAlignment(.center)
            .font(MonoFont.mono(MonoTypeSize.label1))
            .foregroundStyle(set.done ? MonoColor.onPrimary : MonoColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(set.done ? MonoColor.primary : MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
            .onChange(of: text.wrappedValue) { old, new in
                guard focus == field else { return }
                let clean = NumericEntry.sanitize(new, kind: field.entryKind, growing: new.count > old.count)
                if clean != new { text.wrappedValue = clean; return }
                guard !clean.isEmpty else { return } // cleared on tap: nothing typed yet
                set.touched = true
                if set.done { onDoneSetEdited?() } else if field == .load { onLoadEdited?() }
                onMutate()
            }
            // Tester feedback (17 Dec): tapping a box clears it, keeping the old value as a faint hint;
            // leaving it empty puts the old value back.
            .onChange(of: focus) { old, new in
                if new == field {
                    ghost[field] = text.wrappedValue
                    text.wrappedValue = ""
                } else if old == field {
                    if text.wrappedValue.isEmpty, let previous = ghost[field] { text.wrappedValue = previous }
                    if field == .rpe { rpeText = Format.kg(set.rpe) } // show the snapped value
                    ghost[field] = nil
                }
            }
    }
}
