import DesignSystem
import SwiftUI

/// Mid-workout swap (`swap_exercise_1`, F-33): same pattern + owned equipment with estimated start load.
struct SwapSheet: View {
    @Binding var draft: ActiveSessionModel.ExerciseDraft
    let owned: Set<Equipment>
    let onDone: () -> Void
    @State private var pick: Exercise?
    @State private var permanent = false

    var body: some View {
        let current = ExerciseCatalog.exercise(draft.exerciseId)
        let options = current.map { SwapEstimator.alternatives(for: $0, owned: owned) } ?? []
        let blockLabel = ["BLOCK 01 HEAVY COMPOUND", "BLOCK 02 ACCESSORY", "BLOCK 03 FINISHER"][max(0, min(2, draft.planned.block - 1))]

        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                    MonoLabel(text: "Swap · \(blockLabel)", color: MonoColor.primary)
                    MonoHeading(text: current?.name ?? draft.exerciseId, size: MonoTypeSize.display3)
                    MonoLabel(text: "PATTERN: \(current?.pattern.label ?? "UNKNOWN")", color: MonoColor.secondary)
                }

                if options.isEmpty {
                    Text("No alternatives for your owned equipment.")
                        .font(MonoFont.body())
                        .foregroundStyle(MonoColor.secondary)
                        .padding(MonoSpacing.s12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                        .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                } else {
                    VStack(spacing: MonoSpacing.s12) {
                        ForEach(options) { option in
                            optionCard(option, from: current, selected: pick == option)
                        }
                    }
                }

                Text("Starting weight is an estimate — edit before your first set.")
                    .font(MonoFont.body(MonoTypeSize.label1))
                    .foregroundStyle(MonoColor.secondary)

                HStack(spacing: 0) {
                    scopeCell("TODAY ONLY", active: !permanent) { permanent = false }
                    scopeCell("REST OF PROGRAM", active: permanent) { permanent = true }
                }
                .padding(MonoSpacing.s4)
                .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))

                PrimaryButton(title: "Swap", enabled: pick != nil) { apply(from: current) }
                Button(action: onDone) {
                    Text("CANCEL")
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

    private func optionCard(_ option: Exercise, from current: Exercise?, selected: Bool) -> some View {
        Button { pick = option } label: {
            HStack(alignment: .center, spacing: MonoSpacing.s12) {
                VStack(alignment: .leading, spacing: MonoSpacing.s8) {
                    Text(option.name.uppercased())
                        .font(MonoFont.display(MonoTypeSize.headline2))
                        .foregroundStyle(MonoColor.textPrimary)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: MonoSpacing.s8) {
                        Text(option.equipment.label)
                            .font(MonoFont.mono(MonoTypeSize.label3))
                            .foregroundStyle(MonoColor.secondary)
                            .padding(.horizontal, MonoSpacing.s8)
                            .padding(.vertical, MonoSpacing.s4)
                            .background(MonoColor.surfaceLow, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
                            .overlay(Rectangle().stroke(MonoColor.outlineGhost, lineWidth: 1))
                        Text(estimate(option, from: current))
                            .font(MonoFont.mono(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: MonoTypeSize.headline2, weight: .semibold))
                        .foregroundStyle(MonoColor.primary)
                }
            }
            .padding(MonoSpacing.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? MonoColor.surfaceContainer : MonoColor.surfaceLow)
            .overlay(alignment: .leading) {
                if selected { Rectangle().fill(MonoColor.primary).frame(width: 3) }
            }
            .overlay(Rectangle().stroke(selected ? MonoColor.primary : MonoColor.outlineGhost, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func scopeCell(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(MonoFont.mono(MonoTypeSize.label2))
                .tracking(0.8)
                .frame(maxWidth: .infinity, minHeight: 42)
                .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                .background(active ? MonoColor.primary : Color.clear)
        }
        .buttonStyle(.plain)
    }

    private func currentLoad() -> Double {
        draft.sets.compactMap { Double($0.load) }.max() ?? draft.planned.loadKg
    }

    private func estimate(_ option: Exercise, from: Exercise?) -> String {
        guard let from, option.equipment != .bodyweight else { return "reps only" }
        let kg = SwapEstimator.estimateLoad(currentLoad(), from: from.equipment, to: option.equipment)
        return kg > 0 ? "est. \(Format.kg(kg)) kg" : "set your weight"
    }

    private func apply(from: Exercise?) {
        guard let pick, let from else { return }
        let kg = SwapEstimator.estimateLoad(currentLoad(), from: from.equipment, to: pick.equipment)
        draft.exerciseId = pick.id
        draft.swapPermanent = permanent
        for i in draft.sets.indices where !draft.sets[i].done {
            draft.sets[i].load = kg > 0 ? Format.kg(kg) : ""
        }
        onDone()
    }
}
