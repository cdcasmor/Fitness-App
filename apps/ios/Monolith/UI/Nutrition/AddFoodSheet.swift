import DesignSystem
import SwiftUI

/// F7: Food logger with Search (built-in catalog + recents), Recents, Favourites, and Quick Add.
struct AddFoodSheet: View {
    @Bindable var profile: Profile
    let entries: [FoodEntry]
    let onAdd: (FoodEntry) -> Void
    @Environment(\.dismiss) private var dismiss

    enum Tab: String, CaseIterable, Identifiable {
        case search = "Search"
        case recents = "Recents"
        case favourites = "Favourites"
        case quickAdd = "Quick add"
        var id: String { rawValue }
    }

    @State private var tab: Tab = .search
    @State private var query = ""
    @State private var servings: Double = 1.0
    @State private var name = ""
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""

    private var recentItems: [FoodItem] { FoodCatalog.recents(from: entries) }
    private var favouriteItems: [FoodItem] { FoodCatalog.favourites(ids: profile.favoriteFoodIds, recents: recentItems) }
    private var searchResults: [FoodItem] { FoodCatalog.search(FoodCatalog.all + recentItems, query: query) }

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "Add food") { dismiss() }
            modeBar
            if tab != .quickAdd {
                servingBar
            }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                    switch tab {
                    case .search: searchContent
                    case .recents: listContent(recentItems, empty: "Foods you log will appear here for one-tap re-logging.")
                    case .favourites: listContent(favouriteItems, empty: "Tap the star on any food to save it to favourites.")
                    case .quickAdd: quickAddForm
                    }
                }
                .padding(MonoSpacing.s16)
            }
        }
        .monoScreen()
    }

    private var modeBar: some View {
        HStack(spacing: MonoSpacing.s4) {
            ForEach(Tab.allCases) { item in
                let active = tab == item
                Button { tab = item } label: {
                    Text(item.rawValue)
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.secondary)
                        .background(active ? MonoColor.primary : MonoColor.surfaceLow)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.top, MonoSpacing.s12)
    }

    private var servingBar: some View {
        HStack(spacing: MonoSpacing.s8) {
            MonoLabel(text: "Servings", color: MonoColor.secondary)
            Spacer()
            ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { mult in
                let active = servings == mult
                Button { servings = mult } label: {
                    Text("\(Format.kg(mult))×")
                        .font(MonoFont.mono(MonoTypeSize.label2))
                        .padding(.horizontal, MonoSpacing.s8)
                        .padding(.vertical, MonoSpacing.s4)
                        .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                        .background(active ? MonoColor.primary : MonoColor.surfaceContainer)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, MonoSpacing.s16)
        .padding(.top, MonoSpacing.s12)
    }

    private var searchContent: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack(spacing: MonoSpacing.s8) {
                Image(systemName: "magnifyingglass").foregroundStyle(MonoColor.secondary)
                TextField(
                    "",
                    text: $query,
                    prompt: Text("Search foods (chicken, rice, oats...)")
                        .font(MonoFont.body(MonoTypeSize.label1))
                        .foregroundStyle(MonoColor.secondary)
                )
                .font(MonoFont.body())
                .foregroundStyle(MonoColor.textPrimary)
                .autocorrectionDisabled()
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark").foregroundStyle(MonoColor.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(MonoSpacing.s12)
            .background(MonoColor.surfaceHigh)

            listContent(searchResults, empty: "No matching foods. Switch to Quick add to enter custom macros.")
        }
    }

    @ViewBuilder
    private func listContent(_ items: [FoodItem], empty: String) -> some View {
        if items.isEmpty {
            Text(empty)
                .font(MonoFont.body(MonoTypeSize.label1))
                .foregroundStyle(MonoColor.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(MonoSpacing.s16)
                .background(MonoColor.surfaceContainer)
        } else {
            ForEach(items) { item in
                foodRow(item)
            }
        }
    }

    private func foodRow(_ item: FoodItem) -> some View {
        let isFav = profile.favoriteFoodIds.contains(item.id)
        let scaledKcal = Int((Double(item.kcal) * servings).rounded())
        return HStack(spacing: MonoSpacing.s12) {
            Button { toggleFavourite(item.id) } label: {
                Image(systemName: isFav ? "star.fill" : "star")
                    .foregroundStyle(isFav ? MonoColor.primary : MonoColor.secondary)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFav ? "Remove from favourites" : "Add to favourites")

            Button {
                onAdd(FoodCatalog.makeEntry(from: item, servings: servings))
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: MonoSpacing.s4) {
                        Text(item.name)
                            .font(MonoFont.body())
                            .foregroundStyle(MonoColor.textPrimary)
                            .multilineTextAlignment(.leading)
                        Text("\(item.servingLabel) · P \(Int((item.proteinG * servings).rounded()))g · C \(Int((item.carbsG * servings).rounded()))g · F \(Int((item.fatG * servings).rounded()))g")
                            .font(MonoFont.body(MonoTypeSize.label2))
                            .foregroundStyle(MonoColor.secondary)
                    }
                    Spacer()
                    Text("\(scaledKcal)")
                        .font(MonoFont.mono(MonoTypeSize.body))
                        .foregroundStyle(MonoColor.primary)
                }
            }
            .buttonStyle(.plain)
        }
        .padding(MonoSpacing.s12)
        .background(MonoColor.surfaceContainer)
    }

    private var quickAddForm: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            StitchInputField(label: "Meal or item name", tag: "", text: $name)
            StitchInputField(label: "Calories (kcal)", tag: "", text: $kcal, keyboard: .numberPad)
            StitchInputField(label: "Protein (g)", tag: "", text: $protein, keyboard: .decimalPad)
            StitchInputField(label: "Carbs (g)", tag: "", text: $carbs, keyboard: .decimalPad)
            StitchInputField(label: "Fat (g)", tag: "", text: $fat, keyboard: .decimalPad)
            PrimaryButton(
                title: "Log food",
                enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty && Int(kcal) != nil
            ) {
                onAdd(FoodEntry(
                    name: name.trimmingCharacters(in: .whitespaces),
                    kcal: Int(kcal) ?? 0, proteinG: Double(protein) ?? 0,
                    carbsG: Double(carbs) ?? 0, fatG: Double(fat) ?? 0
                ))
            }
        }
    }

    private func toggleFavourite(_ id: String) {
        if let idx = profile.favoriteFoodIds.firstIndex(of: id) { profile.favoriteFoodIds.remove(at: idx) }
        else { profile.favoriteFoodIds.append(id) }
    }
}
