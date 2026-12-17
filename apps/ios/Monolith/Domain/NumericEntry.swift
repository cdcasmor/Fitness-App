import Foundation

/// Cleans what the user types into set fields (Cesar, 16 Dec):
/// weight ≤ 3 whole digits + one decimal part (e.g. 102.5); reps ≤ 2 digits;
/// RPE puts the point in once a second digit comes ("7" → 7, "75" → 7.5), "1" waits for "10", max 10;
/// the saved value snaps to the nearest half (`rpeValue`).
enum NumericEntry {
    enum Kind { case load, reps, rpe }

    /// The RPE to save from what's typed: 1–10, snapped to the nearest 0.5 (RPE is rated in halves).
    static func rpeValue(_ text: String) -> Double? {
        guard let v = Double(text), (1...10).contains(v) else { return nil }
        return (v * 2).rounded() / 2
    }

    static func sanitize(_ raw: String, kind: Kind, growing: Bool = true) -> String {
        let s = raw.replacingOccurrences(of: ",", with: ".")
        switch kind {
        case .reps:
            return String(s.filter(\.isNumber).prefix(2))
        case .load:
            let parts = s.filter { $0.isNumber || $0 == "." }.split(separator: ".", omittingEmptySubsequences: false)
            let whole = String((parts.first ?? "").prefix(3))
            guard parts.count > 1 else { return whole }
            return whole + "." + String(parts[1].prefix(2))
        case .rpe:
            // Tester feedback (17 Dec): no early decimal point. "7" stays 7; "75" → 7.5; "1" waits for "10".
            var t = s.filter { $0.isNumber || $0 == "." }
            if t.hasPrefix(".") { t.removeFirst() }
            if t.hasPrefix("10") { return "10" }
            if let dot = t.firstIndex(of: ".") {
                let whole = String(t[..<dot].prefix(1))
                let frac = String(t[t.index(after: dot)...].filter(\.isNumber).prefix(1))
                return whole + "." + frac
            }
            let digits = String(t.prefix(2))
            guard digits.count == 2, let first = digits.first, let second = digits.last else { return digits }
            return first == "1" && second == "0" ? "10" : "\(first).\(second)"
        }
    }
}
