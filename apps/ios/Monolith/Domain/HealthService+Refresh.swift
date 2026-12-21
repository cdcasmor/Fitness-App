import Foundation

extension HealthService {
    /// Re-reads readiness, sleep and HRV from Apple Health, using logged sessions for training load.
    /// Today calls this on appear: the rings are the only place readiness shows there (M5).
    func refreshReadiness(logs: [WorkoutLog]) async {
        guard isConnected else { return }
        await connect() // asks once for newly added types (heart rate, calories)
        let ordered = logs.sorted { $0.startedAt < $1.startedAt }
        let rpe = ordered.compactMap { log -> Double? in
            log.sets.isEmpty ? nil : log.sets.map(\.rpe).reduce(0, +) / Double(log.sets.count)
        }
        await refresh(sessionRpe: rpe, logged: ordered.map { DateInterval(start: $0.startedAt, end: max($0.startedAt, $0.endedAt)) })
    }
}
