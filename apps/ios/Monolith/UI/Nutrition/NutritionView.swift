import DesignSystem
import SwiftData
import SwiftUI

/// Nutrition Hub (F-12): targets you set, today's log, 28-day consistency heatmap. AI photo logging is M6.
struct NutritionView: View {
    @Bindable var profile: Profile
    @Environment(\.modelContext) private var context
    @Query(sort: \FoodEntry.loggedAt, order: .reverse) private var entries: [FoodEntry]
    @State private var adding = false
    @State private var editingTargets = false

    private var cal: Calendar { NutritionDays.calendar(profile.timeZone) }
    private var today: [FoodEntry] { entries.filter { cal.isDateInToday($0.loggedAt) } }
    private var kcal: Int { today.reduce(0) { $0 + $1.kcal } }
    private var protein: Double { today.reduce(0) { $0 + $1.proteinG } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s16) {
                MonoHeading(text: "Nutrition", size: MonoTypeSize.display2)
                totals
                MonoLabel(text: "28-DAY CONSISTENCY (±10% OF TARGET)")
                heatmap
                HStack {
                    MonoLabel(text: "TODAY'S LOG")
                    Spacer()
                    Button("+ ADD FOOD") { adding = true }.font(MonoFont.mono()).foregroundStyle(MonoColor.primary)
                }
                if today.isEmpty {
                    Text("Nothing logged today.").font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
                }
                ForEach(today) { e in
                    HStack {
                        Text(e.name.uppercased()).font(MonoFont.mono()).foregroundStyle(MonoColor.textPrimary)
                        Spacer()
                        MonoLabel(text: "\(e.kcal) KCAL · P \(Int(e.proteinG))")
                    }
                    .padding(MonoSpacing.s12).background(MonoColor.surface)
                    .contextMenu { Button("Delete", role: .destructive) { context.delete(e) } }
                }
                ComingCard(title: "AI FOOD CAMERA", detail: "Snap a meal, confirm the estimate, log it.", milestone: "M6")
            }
            .padding(MonoSpacing.s16)
        }
        .monoScreen()
        .sheet(isPresented: $adding) { AddFoodSheet { context.insert($0); adding = false } }
        .sheet(isPresented: $editingTargets) { TargetsSheet(profile: profile) }
    }

    private var totals: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s8) {
            HStack {
                MonoLabel(text: "TODAY")
                Spacer()
                Button(profile.kcalTarget > 0 ? "EDIT TARGETS" : "SET TARGETS") { editingTargets = true }
                    .font(MonoFont.mono()).foregroundStyle(MonoColor.primary)
            }
            Text("\(kcal) / \(profile.kcalTarget > 0 ? "\(profile.kcalTarget)" : "—") KCAL")
                .font(MonoFont.display(MonoTypeSize.headline1)).foregroundStyle(MonoColor.textPrimary)
            ProgressView(value: Double(min(kcal, max(profile.kcalTarget, 1))), total: Double(max(profile.kcalTarget, 1)))
                .tint(MonoColor.primary)
            MonoLabel(text: "PROTEIN \(Int(protein)) / \(profile.proteinTargetG > 0 ? "\(profile.proteinTargetG)" : "—") G")
        }
        .monoCard()
    }

    private var heatmap: some View {
        let pairs = entries.map { ($0.loggedAt, $0.kcal) }
        let days = (0..<28).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: .now) }
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
            ForEach(days, id: \.self) { d in
                let k = NutritionDays.kcal(on: d, entries: pairs, tz: profile.timeZone)
                Rectangle()
                    .fill(NutritionDays.withinTarget(k, target: profile.kcalTarget) ? MonoColor.primary
                          : k > 0 ? MonoColor.surfaceHighest : MonoColor.surfaceLow)
                    .aspectRatio(1, contentMode: .fit)
            }
        }
    }
}

struct AddFoodSheet: View {
    let onAdd: (FoodEntry) -> Void
    @State private var name = ""
    @State private var kcal = ""
    @State private var p = ""
    @State private var c = ""
    @State private var f = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                MonoHeading(text: "Add food")
                MonoField(label: "NAME", text: $name)
                MonoField(label: "KCAL", text: $kcal, keyboard: .numberPad)
                MonoField(label: "PROTEIN (G)", text: $p, keyboard: .decimalPad)
                MonoField(label: "CARBS (G)", text: $c, keyboard: .decimalPad)
                MonoField(label: "FAT (G)", text: $f, keyboard: .decimalPad)
                PrimaryButton(title: "Log it", enabled: !name.isEmpty && Int(kcal) != nil) {
                    onAdd(FoodEntry(name: name, kcal: Int(kcal) ?? 0, proteinG: Double(p) ?? 0,
                                    carbsG: Double(c) ?? 0, fatG: Double(f) ?? 0))
                }
            }
            .padding(MonoSpacing.s24)
        }
        .monoScreen()
    }
}

struct TargetsSheet: View {
    @Bindable var profile: Profile
    @Environment(\.dismiss) private var dismiss
    @State private var kcal = ""
    @State private var protein = ""

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            MonoHeading(text: "Daily targets")
            Text("Set your own for now. Automatic targets that adapt to your weight trend arrive in M6.")
                .font(MonoFont.body()).foregroundStyle(MonoColor.secondary)
            MonoField(label: "CALORIES (KCAL)", text: $kcal, keyboard: .numberPad)
            MonoField(label: "PROTEIN (G)", text: $protein, keyboard: .numberPad)
            Spacer()
            PrimaryButton(title: "Save") {
                profile.kcalTarget = Int(kcal) ?? profile.kcalTarget
                profile.proteinTargetG = Int(protein) ?? profile.proteinTargetG
                dismiss()
            }
        }
        .padding(MonoSpacing.s24)
        .monoScreen()
        .onAppear {
            kcal = profile.kcalTarget > 0 ? "\(profile.kcalTarget)" : ""
            protein = profile.proteinTargetG > 0 ? "\(profile.proteinTargetG)" : ""
        }
    }
}
