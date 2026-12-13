import Foundation

/// Pure formatting and block-timing helpers for Active Session (F-07, A1–A3).
enum ActiveSessionMetrics {
    /// Formats elapsed or active duration as `MM:SS` (or `H:MM:SS` when >= 1 hour).
    static func formatClock(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let seconds = clamped % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Formats rest countdown as `MM:SS`.
    static func formatRest(_ remainingSeconds: Int) -> String {
        let clamped = max(0, remainingSeconds)
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }

    /// Current 1-based training day within the active week (`1...daysPerWeek`).
    static func dayNumber(completedSessions: Int, daysPerWeek: Int) -> Int {
        let safeDays = max(1, daysPerWeek)
        return (max(0, completedSessions) % safeDays) + 1
    }

    /// Stitch block header title (`BLOCK 01 // HEAVY COMPOUND`, etc.).
    static func blockTitle(for block: Int) -> String {
        switch block {
        case 1: "BLOCK 01 // HEAVY COMPOUND"
        case 2: "BLOCK 02 // ACCESSORY"
        default: "BLOCK 03 // FINISHER"
        }
    }

    /// Default rest interval per block (PRD §4): heavy 3 min, accessory 75 s, finisher 30 s.
    static func restSeconds(forBlock block: Int) -> TimeInterval {
        switch block {
        case 1: 180
        case 2: 75
        default: 30
        }
    }

    /// Estimated active lifting time in seconds (elapsed minus accumulated rest).
    static func activeSeconds(elapsed: Int, accumulatedRest: Int) -> Int {
        max(0, elapsed - max(0, accumulatedRest))
    }

    /// Zero-padded 2-digit set number (`01`, `02`, ...).
    static func setNumber(_ index: Int) -> String {
        String(format: "%02d", max(1, index + 1))
    }
}
