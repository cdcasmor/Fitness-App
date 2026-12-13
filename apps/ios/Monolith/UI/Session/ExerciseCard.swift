import DesignSystem
import SwiftUI
import UIKit

/// A3: Expandable Stitch exercise card with demo thumbnail, SWAP action, and lime-highlight set table.
struct ExerciseCard: View {
    @Binding var draft: ActiveSessionModel.ExerciseDraft
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onSwap: () -> Void
    let onSetDone: (Int) -> Void

    private var exercise: Exercise? { ExerciseCatalog.exercise(draft.exerciseId) }
    private var completedCount: Int { draft.sets.filter(\.done).count }
    private var activeSetIndex: Int? { draft.sets.firstIndex { !$0.done } }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            headerRow
            if isExpanded {
                setTable
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
        .overlay(alignment: .leading) {
            if isExpanded || completedCount == draft.sets.count {
                Rectangle().fill(MonoColor.primary).frame(width: 2)
            }
        }
        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
    }

    private var headerRow: some View {
        HStack(spacing: MonoSpacing.s12) {
            Button(action: onToggleExpand) {
                HStack(spacing: MonoSpacing.s12) {
                    thumbnail(size: isExpanded ? 54 : 44)
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        Text((exercise?.name ?? draft.exerciseId).uppercased())
                            .font(MonoFont.display(MonoTypeSize.title))
                            .foregroundStyle(MonoColor.textPrimary)
                            .multilineTextAlignment(.leading)
                        Text(subtitleText)
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(completedCount == draft.sets.count ? MonoColor.primary : MonoColor.secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                Button(action: onSwap) {
                    HStack(spacing: MonoSpacing.s4) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                        Text("SWAP")
                            .font(MonoFont.mono(MonoTypeSize.label3))
                    }
                    .foregroundStyle(MonoColor.primary)
                    .padding(.horizontal, MonoSpacing.s8)
                    .padding(.vertical, MonoSpacing.s8)
                    .background(MonoColor.surfaceLow)
                    .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Swap exercise")
            } else {
                Button(action: onToggleExpand) {
                    Image(systemName: completedCount == draft.sets.count ? "checkmark.square.fill" : "chevron.right")
                        .font(.system(size: MonoTypeSize.label1, weight: .semibold))
                        .foregroundStyle(completedCount == draft.sets.count ? MonoColor.primary : MonoColor.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var subtitleText: String {
        let loadPart = draft.planned.loadKg > 0 ? " @ \(Format.kg(draft.planned.loadKg)) KG" : ""
        if isExpanded {
            return "\(draft.sets.count) × \(draft.planned.repMin)–\(draft.planned.repMax)\(loadPart) · RPE \(Format.kg(draft.planned.rpeTarget))"
        }
        return "\(draft.sets.count) × \(draft.planned.repsTarget) · \(completedCount)/\(draft.sets.count) DONE"
    }

    private var setTable: some View {
        VStack(spacing: MonoSpacing.s4) {
            HStack(spacing: MonoSpacing.s4) {
                ForEach(["SET", "KG", "REPS", "RPE", "CHK"], id: \.self) { col in
                    Text(col)
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .tracking(1)
                        .foregroundStyle(MonoColor.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, MonoSpacing.s4)

            ForEach(draft.sets.indices, id: \.self) { i in
                SetRow(
                    index: i,
                    set: $draft.sets[i],
                    isActive: activeSetIndex == i
                ) {
                    onSetDone(draft.planned.block)
                }
            }
        }
    }

    @ViewBuilder
    private func thumbnail(size: CGFloat) -> some View {
        if let name = MediaAssets.exerciseThumbnail(forExerciseId: draft.exerciseId),
           UIImage(named: name) != nil {
            Image(name)
                .resizable().scaledToFill()
                .frame(width: size, height: size).clipped()
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        } else {
            ZStack {
                Rectangle().fill(MonoColor.surfaceLow)
                Text(WorkoutEstimates.equipmentBadge(for: exercise?.equipment))
                    .font(MonoFont.display(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.primary)
            }
            .frame(width: size, height: size)
            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
        }
    }
}

/// Single set logging row matching Stitch `active_session` (full lime when done, lime bottom rule when active).
struct SetRow: View {
    let index: Int
    @Binding var set: ActiveSessionModel.SetDraft
    let isActive: Bool
    let onDone: () -> Void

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
                    Button(Format.kg(v)) { set.rpe = v }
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
    }
}
