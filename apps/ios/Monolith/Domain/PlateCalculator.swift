import Foundation

/// U6: plates per side for a barbell load (greedy, standard gym plates). Pure + tested.
enum PlateCalculator {
    static let standardKg: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]

    /// Returns plates for ONE side, or nil when the load is below the bar or not reachable.
    static func perSide(totalKg: Double, barKg: Double = 20, plates: [Double] = standardKg) -> [Double]? {
        guard totalKg >= barKg else { return nil }
        var remaining = ((totalKg - barKg) / 2 * 100).rounded() / 100
        var result: [Double] = []
        for plate in plates.sorted(by: >) {
            while remaining + 0.0001 >= plate {
                result.append(plate)
                remaining -= plate
            }
        }
        return remaining < 0.01 ? result : nil
    }

    static func describe(totalKg: Double, barKg: Double = 20) -> String? {
        guard let side = perSide(totalKg: totalKg, barKg: barKg) else { return nil }
        if side.isEmpty { return "Empty bar (\(fmt(barKg)) kg)" }
        return "Per side: " + side.map(fmt).joined(separator: " + ") + " · bar \(fmt(barKg)) kg"
    }

    private static func fmt(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%g", v)
    }
}
