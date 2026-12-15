import Foundation

/// Swift mirror of packages/nsod/src/readiness.ts (F-03/F-10, D-35). Pure; same answer key
/// (test-fixtures/nsod/readiness.v1.json). HealthKit aggregation feeds `Input`; nothing here reads it.
enum Readiness {
    enum Signal: String, CaseIterable, Sendable { case hrv, rhr, sleep, rpe, load }
    enum State: String, Sendable { case ready = "READY", calibrating = "CALIBRATING", unavailable = "UNAVAILABLE" }
    enum Band: String, Sendable { case peak = "PEAK", ready = "READY", moderate = "MODERATE", recover = "RECOVER" }

    static let weights: [Signal: Double] = [.hrv: 0.35, .rhr: 0.15, .sleep: 0.25, .rpe: 0.15, .load: 0.10]
    static let sdMin: [Signal: Double] = [.hrv: 5, .rhr: 2, .sleep: 20, .rpe: 0.3, .load: 15]
    static let minBaselineDays = 7, baselineWindow = 28, surplusLockDays = 30
    static let staleHours = 36.0, minWeight = 0.5, deloadRf = -1.5, surplusRf = 1.0

    struct SignalInput: Sendable {
        var today: Double?
        var ageHours: Double = 0
        var baseline: [Double]
    }

    struct Result: Equatable, Sendable {
        let state: State
        let weight: Double
        let rfZ: Double
        let score: Int?
        let band: Band?
        let z: [Signal: Double]
        let deload: Bool
        let surplus: Bool
        let reasons: [String]
    }

    static func round2(_ x: Double) -> Double { (x * 100 + (x >= 0 ? 1e-9 : -1e-9)).rounded() / 100 }

    static func zScore(_ s: Signal, today: Double, baseline: [Double]) -> Double {
        let days = Array(baseline.suffix(baselineWindow))
        let mean = days.reduce(0, +) / Double(days.count)
        let variance = days.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(days.count)
        let sd = max(variance.squareRoot(), sdMin[s]!)
        let direction: Double = (s == .hrv || s == .sleep) ? 1 : -1
        let upper = s == .load ? 0.5 : 3.0
        return round2(min(upper, max(-3, direction * (today - mean) / sd)))
    }

    static func band(forScore score: Int) -> Band {
        if score >= 90 { return .peak }
        if score >= 64 { return .ready }
        if score >= 54 { return .moderate }
        return .recover
    }

    static func score(forRf rf: Double) -> Int { min(100, max(0, Int((75 + 15 * rf + 0.5 + 1e-9).rounded(.down)))) }

    static func composite(_ z: [Signal: Double], healthDenied: Bool = false, rpeDays: Int = 0, readinessDays: Int = 0) -> Result {
        let keys = Signal.allCases.filter { z[$0] != nil }
        let weight = round2(keys.reduce(0) { $0 + weights[$1]! })
        guard weight >= minWeight else {
            let state: State = healthDenied && rpeDays < minBaselineDays ? .unavailable : .calibrating
            return Result(state: state, weight: weight, rfZ: 0, score: nil, band: nil, z: z, deload: false, surplus: false, reasons: [])
        }
        let rf = round2(keys.reduce(0) { $0 + weights[$1]! * z[$1]! } / weight)
        let s = score(forRf: rf)
        let reasons = keys.filter { abs(z[$0]!) >= 1 }.map { key in
            "\(key.rawValue.uppercased()) \(z[key]! > 0 ? "+" : "−")\(String(format: "%.1f", abs(z[key]!))) SD"
        }
        return Result(
            state: .ready, weight: weight, rfZ: rf, score: s, band: band(forScore: s), z: z,
            deload: rf <= deloadRf,
            surplus: readinessDays >= surplusLockDays && rf >= surplusRf && (z[.rpe] ?? -1) >= 0,
            reasons: reasons
        )
    }

    static func compute(_ input: [Signal: SignalInput], healthDenied: Bool = false, readinessDays: Int = 0) -> Result {
        var z: [Signal: Double] = [:]
        for (key, s) in input {
            guard let today = s.today, today.isFinite, s.baseline.suffix(baselineWindow).count >= minBaselineDays else { continue }
            if [.hrv, .rhr, .sleep].contains(key), s.ageHours > staleHours { continue }
            z[key] = zScore(key, today: today, baseline: s.baseline)
        }
        return composite(z, healthDenied: healthDenied, rpeDays: input[.rpe]?.baseline.count ?? 0, readinessDays: readinessDays)
    }
}
