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
    /// Set when this exercise can be moved up to run next.
    var onDoNext: (() -> Void)? = nil
    @State private var prFlash = false
    @State private var showHowTo = false

    private var exercise: Exercise? { ExerciseCatalog.exercise(draft.exerciseId) }
    private var completedCount: Int { draft.sets.filter(\.done).count }
    private var activeSetIndex: Int? { draft.sets.firstIndex { !$0.done } }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            headerRow
            if prFlash { Label("NEW PERSONAL BEST", systemImage: "trophy.fill").font(MonoFont.mono(MonoTypeSize.label1)).foregroundStyle(MonoColor.primary) }
            if isExpanded && !draft.skipped {
                if exercise?.equipment == .barbell, let plates = PlateCalculator.describe(totalKg: draft.planned.loadKg) {
                    Label(plates, systemImage: "scalemass").font(MonoFont.mono(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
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

    private var headerRow: some View {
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

            if isExpanded {
                HStack(spacing: MonoSpacing.s4) {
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
                }
            } else {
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
    }

    /// Weight typed → copy down; set finished → copy its weight and reps down, RPE nudging the weight.
    private func autofill(after i: Int, completed: Bool) {
        let rows = draft.sets.map {
            SetAutofill.Row(load: Double($0.load.replacingOccurrences(of: ",", with: ".")), reps: Int($0.reps) ?? 0,
                            rpe: $0.rpe, done: $0.done, touched: $0.touched)
        }
        let inc = ExerciseCatalog.exercise(draft.exerciseId)?.equipment.incrementKg ?? 0
        let out = completed ? SetAutofill.afterCompletion(rows, completed: i, increment: inc) : SetAutofill.copyLoadDown(rows, from: i)
        for j in out.indices where out[j] != rows[j] {
            draft.sets[j].load = out[j].load.map(Format.kg) ?? draft.sets[j].load
            if out[j].reps != rows[j].reps, out[j].reps > 0 { draft.sets[j].reps = "\(out[j].reps)" }
        }
    }

    private func celebrate(_ i: Int) {
        let set = draft.sets[i]
        let pr = SessionFeedback.isPR(loadKg: Double(set.load) ?? 0, reps: Int(set.reps) ?? 0, previousBest: previousBest)
        SessionFeedback.setCompleted(isPR: pr)
        if pr { withAnimation { prFlash = true } }
    }

    private var subtitleText: String {
        if draft.skipped { return "SKIPPED TODAY" }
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
                    isActive: activeSetIndex == i,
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
