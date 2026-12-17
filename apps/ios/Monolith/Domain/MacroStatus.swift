import Foundation

/// Traffic-light state of one daily macro against its target (green within, amber under, red over).
/// One rule set for the dashboard and the Nutrition tab, so both always agree.
enum MacroStatus: Equatable, Sendable {
    /// No target set, or nothing logged yet.
    case none
    case low
    case good
    case over

    /// Within ±10% of target counts as on target.
    static let band = 0.10

    /// Protein has no "over": eating more than the target is fine for training, so it stays green.
    static func of(id: String, current: Int, target: Int) -> MacroStatus {
        guard target > 0, current > 0 else { return .none }
        let ratio = Double(current) / Double(target)
        if ratio < 1 - band { return .low }
        if ratio > 1 + band, id != "protein" { return .over }
        return .good
    }

    var label: String {
        switch self {
        case .none: ""
        case .low: "Under"
        case .good: "On target"
        case .over: "Over"
        }
    }
}

extension NutritionDays.MacroBar {
    var status: MacroStatus { MacroStatus.of(id: id, current: current, target: target) }
}
