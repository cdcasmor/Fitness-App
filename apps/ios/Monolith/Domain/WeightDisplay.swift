import Foundation

/// Converts between canonical kg storage (NSOD / SwiftData) and the user's display units (Feedback #16).
enum WeightDisplay {
    static let lbPerKg = 2.2046226218

    static func headerLabel(_ units: Units) -> String {
        units == .imperial ? "LB" : "KG"
    }

    static func shortLabel(_ units: Units) -> String {
        units == .imperial ? "lb" : "kg"
    }

    /// Converts canonical kg to display units (rounded to 0.5 lb for imperial).
    static func fromKg(_ kg: Double, units: Units) -> Double {
        guard units == .imperial else { return kg }
        return ((kg * lbPerKg) * 2).rounded() / 2
    }

    /// Converts a user-entered display load back to canonical kg (0.1 kg precision for imperial).
    static func toKg(_ value: Double, units: Units) -> Double {
        guard units == .imperial else { return value }
        return ((value / lbPerKg) * 10).rounded() / 10
    }

    static func formatFromKg(_ kg: Double, units: Units) -> String {
        Format.kg(fromKg(kg, units: units))
    }

    /// Equipment increment in display units (e.g. 2.5 kg -> 5 lb, 5 kg -> 10 lb).
    static func step(incrementKg: Double, units: Units) -> Double {
        guard units == .imperial else { return incrementKg > 0 ? incrementKg : 2.5 }
        guard incrementKg > 0 else { return 5.0 }
        return incrementKg <= 2.5 ? 5.0 : 10.0
    }
}
