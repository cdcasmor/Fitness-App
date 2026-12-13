import Foundation

/// Pure summary telemetry calculations for Workout Complete (PRD F-08, `workout_summary`).
enum WorkoutSummaryMetrics {
    struct Stats: Equatable, Sendable {
        let durationText: String
        let tonnageText: String
        let setsText: String
        let avgRpeText: String
        let totalSets: Int
        let totalVolumeKg: Double
    }

    static func compute(startedAt: Date, endedAt: Date, sets: [LoggedSet]) -> Stats {
        let durationSec = max(0, Int(endedAt.timeIntervalSince(startedAt)))
        let totalVolume = sets.reduce(0.0) { $0 + $1.loadKg * Double($1.reps) }
        let avgRpe: Double? = sets.isEmpty
            ? nil
            : sets.reduce(0.0) { $0 + $1.rpe } / Double(sets.count)
        return Stats(
            durationText: formatDuration(durationSec),
            tonnageText: formatTonnage(totalVolume),
            setsText: "\(sets.count)",
            avgRpeText: formatRpe(avgRpe),
            totalSets: sets.count,
            totalVolumeKg: totalVolume
        )
    }

    static func formatDuration(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let seconds = clamped % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    static func formatTonnage(_ kg: Double) -> String {
        let rounded = Int(max(0, kg).rounded())
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = ","
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: rounded)) ?? "\(rounded)"
    }

    static func formatRpe(_ avgRpe: Double?) -> String {
        guard let avgRpe else { return "—" }
        return String(format: "%.1f", avgRpe)
    }

    static let empty = Stats(
        durationText: "--:--",
        tonnageText: "0",
        setsText: "0",
        avgRpeText: "—",
        totalSets: 0,
        totalVolumeKg: 0
    )
}
