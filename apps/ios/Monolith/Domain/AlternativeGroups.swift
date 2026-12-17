import Foundation

/// R4-6: groups alternatives into photo carousels and picks their card art.
/// Pure and deterministic so carousels never reshuffle between launches.
enum AlternativeGroups {
    struct Section: Identifiable, Equatable {
        let title: String
        let items: [LibraryCatalog.ProtocolItem]
        var id: String { title }
    }

    static let order = ["Combat & HIIT", "Cardio", "Strength & control"]

    static func group(forId id: String) -> String {
        switch id {
        case "alt_boxing", "alt_hiit", "alt_hyrox": return order[0]
        case "alt_run_easy", "alt_run_intervals", "alt_cycle", "alt_row", "alt_swim": return order[1]
        default: return order[2]
        }
    }

    /// Sections in fixed order; empty sections are dropped; item order inside a section is kept.
    static func sections(_ items: [LibraryCatalog.ProtocolItem]) -> [Section] {
        order.compactMap { title in
            let matching = items.filter { group(forId: $0.id) == title }
            return matching.isEmpty ? nil : Section(title: title, items: matching)
        }
    }

    /// Stable hero pick from the bundled photos until per-sport photography lands.
    static func heroAsset(forId id: String) -> String {
        if let photo = ActivityPhoto.forProtocolId(id), photo.isBundled { return photo.rawValue }
        let names = MediaAssets.allHeroNames
        let sum = id.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return names[sum % names.count]
    }

    static func symbol(forId id: String) -> String {
        switch id {
        case "alt_boxing": return "figure.boxing"
        case "alt_hiit": return "figure.highintensity.intervaltraining"
        case "alt_hyrox": return "figure.cross.training"
        case "alt_run_easy", "alt_run_intervals": return "figure.run"
        case "alt_cycle": return "figure.outdoor.cycle"
        case "alt_row": return "figure.rower"
        case "alt_swim": return "figure.pool.swim"
        case "alt_pilates": return "figure.pilates"
        case "alt_calisthenics": return "figure.strengthtraining.functional"
        case "alt_kettlebell": return "dumbbell.fill"
        default: return "figure.mixed.cardio"
        }
    }

    /// Human intensity label from the share of work time spent above easy effort.
    static func intensity(for item: LibraryCatalog.ProtocolItem) -> String {
        let work = item.timedBlocks.filter { !$0.isRest }.count
        let rest = item.timedBlocks.filter(\.isRest).count
        if item.id.contains("easy") || item.id == "alt_pilates" || item.id == "alt_swim" { return "Low" }
        return rest * 2 >= work ? "High" : "Moderate"
    }
}
