import Foundation

/// Cleans what the user types into set fields (Cesar, 16 Dec):
/// weight ≤ 3 whole digits + one decimal part (e.g. 102.5); reps ≤ 2 digits;
/// RPE adds the decimal point by itself after 2–9 ("8" → "8."), "1" waits for "10", max 10.
enum NumericEntry {
    enum Kind { case load, reps, rpe }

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
            var t = s.filter { $0.isNumber || $0 == "." }
            if t.hasPrefix(".") { t.removeFirst() }
            if t == "10" || t.hasPrefix("10") { return "10" }
            if growing, t.count == 1, let d = t.first, ("2"..."9").contains(d) { return t + "." }
            if t.count >= 2, t.first == "1", t.dropFirst().first != "." , t.dropFirst().first != "0" {
                // "15" → "1.5"
                return "1." + String(t.dropFirst().prefix(1))
            }
            let parts = t.split(separator: ".", omittingEmptySubsequences: false)
            let whole = String((parts.first ?? "").prefix(1))
            guard parts.count > 1 else { return whole }
            return whole + "." + String(parts[1].prefix(1))
        }
    }
}
