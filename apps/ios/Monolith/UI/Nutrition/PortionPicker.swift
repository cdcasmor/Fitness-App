import DesignSystem
import SwiftUI

/// The portion step (owner, 22 Dec): pick how much you ate before a food is logged.
/// Grams/ml for weighed foods (default one serving), servings otherwise; live macros; one Log button.
struct PortionPicker: View {
    let item: FoodItem
    var source: String? = nil
    let onLog: (FoodEntry) -> Void
    @State private var choice: Portion.Choice
    @State private var text: String
    @FocusState private var editing: Bool

    init(item: FoodItem, source: String? = nil, onLog: @escaping (FoodEntry) -> Void) {
        self.item = item
        self.source = source
        self.onLog = onLog
        let start = Portion.defaultChoice(for: item)
        _choice = State(initialValue: start)
        _text = State(initialValue: Self.format(start.amount))
    }

    private var hasWeight: Bool { Portion.baseAmount(item.servingLabel) != nil }
    private var entry: FoodEntry { Portion.entry(item, choice: choice) }

    var body: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s16) {
            VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                if let source { MonoLabel(text: source, color: MonoColor.primary) }
                Text(item.name).font(MonoFont.display(MonoTypeSize.headline2)).foregroundStyle(MonoColor.textPrimary)
                Text("Listed per \(item.servingLabel) · \(item.kcal) kcal")
                    .font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }
            if hasWeight {
                DayWeekToggle(weekly: Binding(get: { choice.unit == .servings }, set: { switchUnit($0 ? .servings : .grams) }),
                              first: Portion.baseAmount(item.servingLabel)?.suffix == "ml" ? "Millilitres" : "Grams",
                              second: "Servings")
            }
            amountRow
            presetRow
            macros
            PrimaryButton(title: "Log \(Portion.label(choice, item: item)) →", enabled: choice.amount > 0) {
                onLog(entry)
            }
        }
        .padding(MonoSpacing.s16)
        .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
    }

    private var amountRow: some View {
        HStack(spacing: MonoSpacing.s12) {
            stepButton("minus") { set(max(0, choice.amount - Portion.step(choice.unit))) }
            HStack(alignment: .firstTextBaseline, spacing: MonoSpacing.s4) {
                TextField("", text: $text)
                    .keyboardType(.decimalPad).focused($editing).multilineTextAlignment(.trailing)
                    .font(MonoFont.number(MonoTypeSize.title)).foregroundStyle(MonoColor.textPrimary)
                    .onChange(of: text) { _, new in
                        if let v = Double(new.replacingOccurrences(of: ",", with: ".")) { choice.amount = v }
                    }
                Text(unitWord).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, MonoSpacing.s8)
            .background(MonoColor.surfaceHigh, in: RoundedRectangle(cornerRadius: MonoRadius.control, style: .continuous))
            stepButton("plus") { set(choice.amount + Portion.step(choice.unit)) }
        }
    }

    private var presetRow: some View {
        HStack(spacing: MonoSpacing.s8) {
            ForEach(Portion.presets(choice.unit, item: item), id: \.self) { value in
                let active = abs(choice.amount - value) < 0.001
                Button { set(value) } label: {
                    Text(choice.unit == .grams ? Self.format(value) : "\(Self.format(value))×")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                        .background(active ? MonoColor.primary : MonoColor.surfaceHigh, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var macros: some View {
        HStack(spacing: MonoSpacing.s8) {
            stat("\(entry.kcal)", "KCAL")
            stat(Self.format(entry.proteinG.rounded()), "PROTEIN")
            stat(Self.format(entry.carbsG.rounded()), "CARBS")
            stat(Self.format(entry.fatG.rounded()), "FAT")
        }
    }

    private var unitWord: String {
        choice.unit == .grams ? (Portion.baseAmount(item.servingLabel)?.suffix ?? "g") : (choice.amount == 1 ? "serving" : "servings")
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(MonoFont.number(MonoTypeSize.body)).foregroundStyle(MonoColor.textPrimary)
            Text(label).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func stepButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(MonoFont.mono(MonoTypeSize.body)).foregroundStyle(MonoColor.textPrimary)
                .frame(width: 44, height: 44).background(MonoColor.surfaceHigh, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(icon == "plus" ? "More" : "Less")
    }

    private func set(_ value: Double) {
        editing = false
        choice.amount = (value * 100).rounded() / 100
        text = Self.format(choice.amount)
    }

    /// Keeps the same amount of food when switching units (e.g. 150 g of a 100 g serving = 1.5 servings).
    private func switchUnit(_ unit: Portion.Unit) {
        guard unit != choice.unit, let base = Portion.baseAmount(item.servingLabel)?.value else { return }
        let value = unit == .servings ? choice.amount / base : choice.amount * base
        choice.unit = unit
        set(unit == .servings ? (value * 4).rounded() / 4 : value.rounded())
    }

    static func format(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%g", (v * 100).rounded() / 100)
    }
}

/// The portion step as its own sheet, for foods picked from search, recents or favourites.
struct PortionSheet: View {
    let item: FoodItem
    let onLog: (FoodEntry) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "How much?") { dismiss() }
            ScrollView { PortionPicker(item: item, onLog: onLog).padding(MonoSpacing.s16) }
        }
        .monoScreen()
        .presentationDetents([.medium, .large])
    }
}
