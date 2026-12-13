import DesignSystem
import SwiftUI

/// Mid-workout swap (F-33): same pattern + owned equipment; estimated load shown greyed, editable.
struct SwapSheet: View {
    @Binding var draft: ActiveSessionModel.ExerciseDraft
    let owned: Set<Equipment>
    let onDone: () -> Void
    @State private var pick: Exercise?
    @State private var permanent = false

    var body: some View {
        let current = ExerciseCatalog.exercise(draft.exerciseId)
        let options = current.map { SwapEstimator.alternatives(for: $0, owned: owned) } ?? []
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoLabel(text: "SWAP // \(current?.pattern.label ?? "")", color: MonoColor.primary)
                MonoHeading(text: current?.name ?? draft.exerciseId)
                if options.isEmpty {
                    Text("No alternatives for your equipment.").font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
                }
                ForEach(options) { o in
                    ChoiceTile(title: "\(o.name.uppercased())\n\(o.equipment.label) · \(estimate(o, from: current))",
                               selected: pick == o) { pick = o }
                }
                MonoLabel(text: "Starting weight is an estimate — edit before your first set.")
                HStack(spacing: MonoSpacing.s8) {
                    ChoiceTile(title: "TODAY ONLY", selected: !permanent) { permanent = false }
                    ChoiceTile(title: "REST OF PROGRAM", selected: permanent) { permanent = true }
                }
                PrimaryButton(title: "Swap", enabled: pick != nil) { apply(from: current) }
                SecondaryButton(title: "Cancel", action: onDone)
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }

    private func currentLoad() -> Double {
        draft.sets.compactMap { Double($0.load) }.max() ?? draft.planned.loadKg
    }

    private func estimate(_ o: Exercise, from: Exercise?) -> String {
        guard let from, o.equipment != .bodyweight else { return "REPS ONLY" }
        let kg = SwapEstimator.estimateLoad(currentLoad(), from: from.equipment, to: o.equipment)
        return kg > 0 ? "EST. \(Format.kg(kg)) KG" : "SET YOUR WEIGHT"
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
