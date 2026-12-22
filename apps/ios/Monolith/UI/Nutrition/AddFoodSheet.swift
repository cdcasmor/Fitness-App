import DesignSystem
import SwiftData
import SwiftUI

/// F7 + N1: Food logger with live USDA/Open Food Facts search, local fallback, barcode scanner,
/// custom foods (SwiftData + sync), Recents, Favourites, Quick Add, and the AI photo log: the one place to log food.
struct AddFoodSheet: View {
    @Bindable var profile: Profile
    let entries: [FoodEntry]
    let onAdd: (FoodEntry) -> Void
    /// Opens the AI photo log (one + for every way of logging food, approved 18 Dec).
    var onPhoto: (() -> Void)? = nil
    /// Where the sheet opens (Fuel's + menu, 22 Dec): search by default, the barcode scanner, or Quick add.
    var start: Start = .search
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CustomFood.updatedAt, order: .reverse) private var customFoods: [CustomFood]

    enum Tab: String, CaseIterable, Identifiable {
        case search = "Search"
        case recents = "Recents"
        case favourites = "Favourites"
        case quickAdd = "Quick add"
        var id: String { rawValue }
    }

    enum Start: String, Identifiable {
        case search, barcode, quickAdd
        var id: String { rawValue }
    }

    @State private var tab: Tab = .search
    @State private var applied = false
    @State private var query = ""
    @State private var servings: Double = 1.0
    @State private var remoteResults: [FoodItem] = []
    @State private var searchingRemote = false
    @State private var remoteNote: String?
    @State private var showBarcodeScanner = false
    @State private var showCreateCustom = false

    private var customItems: [FoodItem] { customFoods.map(\.asFoodItem) }
    private var recentItems: [FoodItem] {
        var seen: Set<String> = []
        return (customItems + FoodCatalog.recents(from: entries)).filter { seen.insert($0.name.lowercased()).inserted }
    }
    private var favouriteItems: [FoodItem] {
        FoodCatalog.favourites(ids: profile.favoriteFoodIds, recents: customItems + recentItems + remoteResults)
    }
    private var searchResults: [FoodItem] {
        let local = FoodCatalog.search(customItems + FoodCatalog.all + recentItems, query: query)
        guard !remoteResults.isEmpty else { return local }
        var seen = Set(local.map { $0.id })
        return local + remoteResults.filter { seen.insert($0.id).inserted }
    }

    var body: some View {
        VStack(spacing: 0) {
            nutritionSheetHeader(title: "Add food") { dismiss() }
            modeBar
            if tab != .quickAdd { servingBar }
            ScrollView {
                VStack(alignment: .leading, spacing: MonoSpacing.s12) {
                    switch tab {
                    case .search: searchContent
                    case .recents: listContent(recentItems, empty: "Logged and custom foods appear here for one-tap re-logging.")
                    case .favourites: listContent(favouriteItems, empty: "Tap the star on any food to save it to favourites.")
                    case .quickAdd: QuickAddFoodForm(onAdd: onAdd)
                    }
                }
                .padding(MonoSpacing.s16)
            }
        }
        .monoScreen()
        .onAppear {
            guard !applied else { return }
            applied = true
            switch start {
            case .search: break
            case .barcode: showBarcodeScanner = true
            case .quickAdd: tab = .quickAdd
            }
        }
        .task { await CustomFoodSync.pull(into: context) }
        .task(id: query) { await runRemoteSearch(for: query) }
        .sheet(isPresented: $showBarcodeScanner) {
            BarcodeScannerSheet(servings: servings) { item in
                onAdd(FoodCatalog.makeEntry(from: item, servings: servings))
            }
        }
        .sheet(isPresented: $showCreateCustom) {
            CreateCustomFoodSheet { food, logNow in
                if logNow { onAdd(FoodCatalog.makeEntry(from: food.asFoodItem, servings: servings)) }
            }
        }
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
                        .background(active ? MonoColor.primary : MonoColor.surfaceLow, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, MonoSpacing.s16).padding(.top, MonoSpacing.s12)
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
                        .padding(.horizontal, MonoSpacing.s8).padding(.vertical, MonoSpacing.s4)
                        .foregroundStyle(active ? MonoColor.onPrimary : MonoColor.textPrimary)
                        .background(active ? MonoColor.primary : MonoColor.surfaceContainer, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, MonoSpacing.s16).padding(.top, MonoSpacing.s12)
    }

    private var searchContent: some View {
        VStack(alignment: .leading, spacing: MonoSpacing.s12) {
            HStack(spacing: MonoSpacing.s8) {
                Image(systemName: "magnifyingglass").foregroundStyle(MonoColor.secondary)
                TextField("", text: $query, prompt: Text("Search USDA, Open Food Facts, or custom...")
                    .font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary))
                    .font(MonoFont.body()).foregroundStyle(MonoColor.textPrimary).autocorrectionDisabled()
                if !query.isEmpty {
                    Button { query = "" } label: { Image(systemName: "xmark").foregroundStyle(MonoColor.secondary) }
                        .buttonStyle(.plain)
                }
                Button { showBarcodeScanner = true } label: {
                    Image(systemName: "barcode.viewfinder").foregroundStyle(MonoColor.primary)
                }
                .buttonStyle(.plain).accessibilityLabel("Scan barcode")
            }
            .padding(MonoSpacing.s12).background(MonoColor.surfaceHigh, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))

            HStack(spacing: MonoSpacing.s8) {
                if let onPhoto { SecondaryButton(title: "Photo") { onPhoto() } }
                SecondaryButton(title: "Barcode") { showBarcodeScanner = true }
                SecondaryButton(title: "+ Custom") { showCreateCustom = true }
            }

            if searchingRemote {
                HStack(spacing: MonoSpacing.s8) {
                    ProgressView().tint(MonoColor.primary)
                    MonoLabel(text: "Searching food database...", color: MonoColor.secondary)
                }
            } else if let remoteNote {
                Text(remoteNote).font(MonoFont.body(MonoTypeSize.label2)).foregroundStyle(MonoColor.secondary)
            }

            listContent(searchResults, empty: "No matching foods. Scan a barcode or create a custom food.")
        }
    }

    @ViewBuilder
    private func listContent(_ items: [FoodItem], empty: String) -> some View {
        if items.isEmpty {
            Text(empty).font(MonoFont.body(MonoTypeSize.label1)).foregroundStyle(MonoColor.secondary)
                .frame(maxWidth: .infinity, alignment: .leading).padding(MonoSpacing.s16)
                .background(MonoColor.surfaceContainer, in: RoundedRectangle(cornerRadius: MonoRadius.card, style: .continuous))
        } else {
            ForEach(items) { item in
                FoodPickerRow(
                    item: item,
                    servings: servings,
                    isFavourite: profile.favoriteFoodIds.contains(item.id),
                    onToggleFavourite: { toggleFavourite(item.id) },
                    onSelect: { onAdd(FoodCatalog.makeEntry(from: item, servings: servings)) }
                )
            }
        }
    }

    private func runRemoteSearch(for text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { remoteResults = []; remoteNote = nil; return }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        searchingRemote = true
        defer { searchingRemote = false }
        do {
            remoteResults = try await FoodDatabaseClient().search(query: trimmed)
            remoteNote = nil
        } catch AiAuthError.signedOut {
            remoteResults = []
            remoteNote = "Showing offline catalog · \(AiAuthError.signedOut.localizedDescription)"
        } catch {
            remoteResults = []
            remoteNote = "Offline — showing built-in and custom foods."
        }
    }

    private func toggleFavourite(_ id: String) {
        if let idx = profile.favoriteFoodIds.firstIndex(of: id) { profile.favoriteFoodIds.remove(at: idx) }
        else { profile.favoriteFoodIds.append(id) }
    }
}
