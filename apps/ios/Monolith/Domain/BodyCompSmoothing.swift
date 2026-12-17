import Foundation

/// Pure F-14 body-composition smoothing (±1.5% cap, scan anchors, 14-day rolling average).
enum BodyCompSmoothing {
    static let maxPhotoDeltaPct = 1.5
    static let windowDays = 14

    struct Reading: Codable, Equatable, Identifiable, Sendable {
        var id: UUID = UUID()
        var recordedAt: Date
        var rawBfPct: Double
        var smoothedBfPct: Double
        var confidence: Double
        var isScanAnchor: Bool
        var modality: String
        var weightKg: Double?
        var skeletalMuscleMassKg: Double?
    }

    struct Result: Equatable, Sendable {
        let rawBfPct: Double
        let cappedBfPct: Double
        let smoothedBfPct: Double
        let clampedToCap: Bool
    }

    static func roundTenth(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }

    /// Applies F-14 rules:
    /// 1. Scan anchors are never capped and immediately anchor the trend.
    /// 2. Photo estimates are capped to ±1.5% vs baseline.
    /// 3. Photo estimates average readings in the 14-day window (scan anchors weighted 2×).
    static func smooth(
        rawBfPct: Double,
        baselineBfPct: Double?,
        history: [Reading],
        now: Date = .now,
        isScanAnchor: Bool = false
    ) -> Result {
        let raw = roundTenth(rawBfPct)
        if isScanAnchor {
            return Result(rawBfPct: raw, cappedBfPct: raw, smoothedBfPct: raw, clampedToCap: false)
        }

        var capped = raw
        var clamped = false
        if let base = baselineBfPct {
            let lo = roundTenth(base - maxPhotoDeltaPct)
            let hi = roundTenth(base + maxPhotoDeltaPct)
            if raw < lo {
                capped = lo
                clamped = true
            } else if raw > hi {
                capped = hi
                clamped = true
            }
        }

        let cutoff = now.addingTimeInterval(-Double(windowDays) * 86_400)
        var sum = capped
        var weight = 1.0
        for item in history where item.recordedAt >= cutoff && item.recordedAt <= now {
            let w = item.isScanAnchor ? 2.0 : 1.0
            sum += item.smoothedBfPct * w
            weight += w
        }

        return Result(
            rawBfPct: raw,
            cappedBfPct: capped,
            smoothedBfPct: roundTenth(sum / weight),
            clampedToCap: clamped
        )
    }

    static func makePreview(from readings: [Reading], weightKg: Double) -> BodyCompModels.ResultPreview {
        guard let latest = readings.sorted(by: { $0.recordedAt < $1.recordedAt }).last else {
            return BodyCompModels.ResultPreview.placeholder(weightKg: weightKg)
        }
        let sorted = readings.sorted { $0.recordedAt < $1.recordedAt }.suffix(12)
        let points = Array(sorted.enumerated()).map { idx, r in
            BodyCompModels.TrendPoint(
                id: idx + 1,
                weekLabel: String(format: "W%02d", idx + 1),
                rawPct: r.rawBfPct,
                smoothedPct: r.smoothedBfPct,
                isScanAnchor: r.isScanAnchor
            )
        }
        let firstSmoothed = sorted.first?.smoothedBfPct ?? latest.smoothedBfPct
        return BodyCompModels.ResultPreview(
            smoothedBodyFatPct: latest.smoothedBfPct,
            rawBodyFatPct: latest.rawBfPct,
            confidence: latest.confidence,
            fourWeekDeltaPct: roundTenth(latest.smoothedBfPct - firstSmoothed),
            weightKg: latest.weightKg ?? (weightKg > 0 ? weightKg : 80.0),
            trend: points
        )
    }
}

/// Persists smoothed body-comp readings and scan anchors locally on device.
final class BodyCompStore: @unchecked Sendable {
    static let shared = BodyCompStore()
    static let defaultKey = "monolith.bodyCompReadings.v1"

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = BodyCompStore.defaultKey) {
        self.defaults = defaults
        self.key = key
    }

    func loadAll() -> [BodyCompSmoothing.Reading] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([BodyCompSmoothing.Reading].self, from: data)) ?? []
    }

    func replaceAll(_ readings: [BodyCompSmoothing.Reading]) {
        if let data = try? JSONEncoder().encode(readings) {
            defaults.set(data, forKey: key)
        }
    }

    func append(_ reading: BodyCompSmoothing.Reading) {
        var all = loadAll()
        all.append(reading)
        if let data = try? JSONEncoder().encode(all) {
            defaults.set(data, forKey: key)
        }
    }
}
