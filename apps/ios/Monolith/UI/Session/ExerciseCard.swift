import DesignSystem
import SwiftUI
import UIKit

/// A3/C3: Expandable Stitch exercise card with SWAP, SKIP, + ADD SET, and editable set rows.
struct ExerciseCard: View {
    @Binding var draft: ActiveSessionModel.ExerciseDraft
    let isExpanded: Bool
    let onToggleExpand: () -> Void
    let onSwap: () -> Void
    let onToggleSkip: () -> Void
    let onAddSet: () -> Void
    let onMutate: () -> Void
    let onSetDone: (Int) -> Void
    var previousBest: Double? = nil
    var previousSessionE1rm: Double? = nil
    var units: Units = .metric
    /// Set when this exercise can be moved up to run next.
    var onDoNext: (() -> Void)? = nil
    /// Set when this exercise can be removed from today's session.
    var onRemoveExercise: (() -> Void)? = nil
    @State private var prFlash = false
    @State private var showHowTo = false
    @State private var cardDragX: CGFloat = 0

    private var exercise: Exercise? { ExerciseCatalog.exercise(draft.exerciseId) }
    private var completedCount: Int { draft.sets.filter(\.done).count }
    private var activeSetIndex: Int? { draft.sets.firstIndex { !$0.done } }

    var body: some View {
        ZStack(alignment: .trailing) {
            if !isExpanded, onRemoveExercise != nil, cardDragX < 0 {
                Label("REMOVE", systemImage: "trash")
                    .font(MonoFont.mono(MonoTypeSize.label2))
                    .foregroundStyle(MonoColor.onPrimary)
                    .padding(.horizontal, MonoSpacing.s16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .background(Color.red.opacity(0.85), in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            cardContent
                .offset(x: isExpanded ? 0 : cardDragX)
                .simultaneousGesture(cardSwipe)
        }
        .clipped()
        .contextMenu {
            if let onDoNext {
                Button("Do next", systemImage: "arrow.up.to.line", action: onDoNext)
            }
            if let onRemoveExercise {
                Button("Remove from session", systemImage: "trash", role: .destructive, action: onRemoveExercise)
            }
        }
        .sheet(isPresented: $showHowTo) {
            if let exercise {
                NavigationStack {
                    ExerciseDetailView(exercise: exercise)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showHowTo = false } } }
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    private var cardSwipe: some Gesture {
        DragGesture(minimumDistance: 28)
            .onChanged { v in
                guard !isExpanded, onRemoveExercise != nil,
                      abs(v.translation.width) > abs(v.translation.height),
                      v.translation.width < 0 else { return }
                cardDragX = max(-110, v.translation.width)
            }
            .onEnded { v in
                if !isExpanded, v.translation.width < -SwipeRules.threshold, let onRemoveExercise {
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                    onRemoveExercise()
                }
                withAnimation(.spring(duration: 0.25)) { cardDragX = 0 }
            }
    }

    private var cardContent: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            headerRow
            if prFlash { Label("NEW PERSONAL BEST", systemImage: "trophy.fill").font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary) }
            if isExpanded && !draft.skipped {
                if exercise?.equipment == .barbell, let plates = PlateCalculator.describe(totalKg: draft.planned.loadKg) {
                    Label(plates, systemImage: "scalemass").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
                }
                if let note = draft.autofillNote {
                    Text(note)
                        .font(MonoFont.mono(MonoTypeSize.label3))
                        .foregroundStyle(MonoColor.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let warning = draft.rpeWarning {
                    HStack(alignment: .top, spacing: MonoSpacing.s8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: MonoTypeSize.label2, weight: .semibold))
                            .foregroundStyle(MonoColor.statusLow)
                        Text(warning)
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.statusLow)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button { draft.rpeWarning = nil } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: MonoTypeSize.label3, weight: .bold))
                                .foregroundStyle(MonoColor.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Dismiss RPE check")
                    }
                    .padding(MonoSpacing.s8)
                    .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.all, style: .continuous))
                }
                setTable
            } else if isExpanded && draft.skipped {
                Text("Skipped for this session. Tap RESTORE above to include it again.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)
            }
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        .opacity(draft.skipped ? 0.65 : 1)
    }

    private var headerRow: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack(spacing: MonoSpacing.s8) {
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
                                .foregroundStyle(draft.skipped ? MonoColor.secondary : (completedCount == draft.sets.count ? MonoColor.primary : MonoColor.secondary))
                        }
                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(.plain)

                if !isExpanded {
                    if let onDoNext {
                        SessionHeaderAction(icon: "arrow.up.to.line", label: "DO NEXT", accent: true, action: onDoNext)
                            .accessibilityHint("Moves this exercise to right after the current one")
                    }
                    Button(action: onToggleExpand) {
                        if draft.skipped {
                            MonoLabel(text: "SKIPPED", color: MonoColor.secondary)
                        } else {
                            Image(systemName: completedCount == draft.sets.count ? "checkmark.square.fill" : "chevron.right")
                                .font(.system(size: MonoTypeSize.label1, weight: .semibold))
                                .foregroundStyle(completedCount == draft.sets.count ? MonoColor.primary : MonoColor.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            if isExpanded {
                HStack(spacing: MonoSpacing.s8) {
                    if !draft.skipped {
                        SessionHeaderAction(icon: "info.circle", label: "HOW", accent: false) { showHowTo = true }
                        SessionHeaderAction(icon: "arrow.triangle.2.circlepath", label: "SWAP", accent: true, action: onSwap)
                    }
                    SessionHeaderAction(
                        icon: draft.skipped ? "arrow.uturn.backward" : "forward.end",
                        label: draft.skipped ? "RESTORE" : "SKIP",
                        accent: false,
                        action: onToggleSkip
                    )
                    Spacer(minLength: 0)
                }
            }
        }
    }

    /// Delegates to ExerciseDraft so checkbox, swipe, Watch, and Live Activity stay identical (M1/#15/#16).
    private func autofill(after i: Int, completed: Bool) {
        draft.autofill(after: i, completed: completed, previousSessionE1rm: previousSessionE1rm, units: units)
    }

    private func celebrate(_ i: Int) {
        let set = draft.sets[i]
        let loadKg = WeightDisplay.toKg(Double(set.load.replacingOccurrences(of: ",", with: ".")) ?? 0, units: units)
        let pr = SessionFeedback.isPR(loadKg: loadKg, reps: Int(set.reps) ?? 0, previousBest: previousBest)
        SessionFeedback.setCompleted(isPR: pr)
        if pr { withAnimation { prFlash = true } }
    }

    private var subtitleText: String {
        if draft.skipped { return "SKIPPED TODAY" }
        let unitHdr = WeightDisplay.headerLabel(units)
        let loadPart = draft.planned.loadKg > 0 ? " @ \(WeightDisplay.formatFromKg(draft.planned.loadKg, units: units)) \(unitHdr)" : ""
        if isExpanded {
            return "\(draft.sets.count) × \(draft.planned.repMin)–\(draft.planned.repMax)\(loadPart) · RPE \(Format.kg(draft.planned.rpeTarget))"
        }
        return "\(draft.sets.count) × \(draft.planned.repsTarget) · \(completedCount)/\(draft.sets.count) DONE"
    }

    private var setTable: some View {
        let step = WeightDisplay.step(incrementKg: exercise?.equipment.incrementKg ?? 2.5, units: units)
        return VStack(spacing: MonoSpacing.s4) {
            HStack(spacing: MonoSpacing.s4) {
                ForEach(["SET", WeightDisplay.headerLabel(units), "REPS", "RPE", "CHK"], id: \.self) { col in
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
                    isActive: activeSetIndex == i,
                    loadStep: step,
                    onDone: { autofill(after: i, completed: true); celebrate(i); onSetDone(draft.planned.block) },
                    onMutate: onMutate,
                    onRemove: draft.sets.count > 1 && !draft.sets[i].done ? {
                        withAnimation { _ = draft.sets.remove(at: i) }
                        onMutate()
                    } : nil,
                    onLoadEdited: { autofill(after: i, completed: false) },
                    onDoneSetEdited: { autofill(after: i, completed: true) }
                )
            }

            Button(action: onAddSet) {
                HStack(spacing: MonoSpacing.s8) {
                    Image(systemName: "plus")
                        .font(.system(size: MonoTypeSize.label2, weight: .bold))
                    Text("ADD SET")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .tracking(1)
                }
                .foregroundStyle(MonoColor.primary)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.top, MonoSpacing.s4)
        }
    }

    @ViewBuilder
    private func thumbnail(size: CGFloat) -> some View {
        if let name = MediaAssets.exerciseThumbnail(forExerciseId: draft.exerciseId),
           UIImage(named: name) != nil {
            Image(name)
                .resizable().scaledToFill().allowsHitTesting(false)
                .frame(width: size, height: size).clipShape(RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
        } else {
            ZStack {
                Rectangle().fill(MonoColor.surfaceLow)
                Text(WorkoutEstimates.equipmentBadge(for: exercise?.equipment))
                    .font(MonoFont.display(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.primary)
            }
            .frame(width: size, height: size)
        }
    }
}
