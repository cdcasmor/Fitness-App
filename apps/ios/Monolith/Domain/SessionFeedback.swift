import Foundation
import UIKit

/// U7: haptics + personal-record detection during a session (pure PR math, tested).
enum SessionFeedback {
    /// Best estimated 1RM per exercise across all logged sessions.
    static func bests(from sets: [LoggedSet]) -> [String: Double] {
        sets.reduce(into: [:]) { acc, s in
            let e = HistoryMetrics.estimated1RM(loadKg: s.loadKg, reps: s.reps)
            acc[s.exerciseId] = max(acc[s.exerciseId] ?? 0, e)
        }
    }

    /// A set is a PR when its e1RM beats the previous best by more than 0.5 kg (needs history to exist).
    static func isPR(loadKg: Double, reps: Int, previousBest: Double?) -> Bool {
        guard let previousBest, previousBest > 0, loadKg > 0, reps > 0 else { return false }
        return HistoryMetrics.estimated1RM(loadKg: loadKg, reps: reps) > previousBest + 0.5
    }

    @MainActor static func setCompleted(isPR: Bool) {
        if isPR {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }
}
