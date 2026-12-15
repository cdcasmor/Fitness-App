import Foundation

/// Pure analytics for session history and per-exercise PR trends derived from saved `WorkoutLog` sets.
enum HistoryMetrics {
    struct SessionRecord: Sendable {
        let label: String
        let startedAt: Date
        let endedAt: Date
        let sets: [LoggedSet]

        init(label: String, startedAt: Date, endedAt: Date, sets: [LoggedSet]) {
            self.label = label
            self.startedAt = startedAt
            self.endedAt = endedAt
            self.sets = sets
        }

        @MainActor
        init(log: WorkoutLog) {
            self.label = log.sessionLabel
            self.startedAt = log.startedAt
            self.endedAt = log.endedAt
            self.sets = log.sets
        }
    }

    struct TopSet: Identifiable, Equatable, Sendable {
        var id: String { "\(exerciseId)-\(loadKg)-\(reps)" }
        let exerciseId: String
        let exerciseName: String
        let loadKg: Double
        let reps: Int
        let rpe: Double
        let estimated1RMKg: Double
    }

    struct SessionSummary: Equatable, Sendable {
        let durationMinutes: Int
        let durationLabel: String
        let totalSets: Int
        let totalVolumeKg: Double
        let topSets: [TopSet]
    }

    struct ExercisePoint: Identifiable, Equatable, Sendable {
        let id: String
        let date: Date
        let bestLoadKg: Double
        let bestReps: Int
        let bestRpe: Double
        let estimated1RMKg: Double
        let totalVolumeKg: Double
        let setCount: Int
        let isPR: Bool
    }

    struct ExerciseHistory: Equatable, Sendable {
        let exerciseId: String
        let points: [ExercisePoint]
        let bestLoadKg: Double
        let bestE1RMKg: Double
        let totalSessions: Int
        let totalSets: Int
    }

    static func durationMinutes(startedAt: Date, endedAt: Date) -> Int {
        max(1, Int(endedAt.timeIntervalSince(startedAt) / 60))
    }

    static func formatDuration(minutes: Int) -> String {
        let clamped = max(1, minutes)
        if clamped < 60 { return "\(clamped) MIN" }
        let hours = clamped / 60
        let mins = clamped % 60
        return mins == 0 ? "\(hours)H" : "\(hours)H \(mins)M"
    }

    /// Epley estimated 1RM for display history only (never drives NSOD targets).
    static func estimated1RM(loadKg: Double, reps: Int) -> Double {
        guard loadKg > 0, reps > 0 else { return 0 }
        if reps == 1 { return loadKg }
        let raw = loadKg * (1.0 + Double(reps) / 30.0)
        return (raw * 2).rounded() / 2
    }

    static func totalVolumeKg(sets: [LoggedSet]) -> Double {
        sets.reduce(0) { $0 + ($1.loadKg * Double($1.reps)) }
    }

    static func topSets(in sets: [LoggedSet], limit: Int = 3) -> [TopSet] {
        let grouped = Dictionary(grouping: sets, by: \.exerciseId)
        let bestPerExercise: [TopSet] = grouped.compactMap { exerciseId, group in
            guard let best = group.max(by: isBetterSet) else { return nil }
            let name = ExerciseCatalog.exercise(exerciseId)?.name ?? exerciseId
            return TopSet(
                exerciseId: exerciseId,
                exerciseName: name,
                loadKg: best.loadKg,
                reps: best.reps,
                rpe: best.rpe,
                estimated1RMKg: estimated1RM(loadKg: best.loadKg, reps: best.reps)
            )
        }
        return bestPerExercise
            .sorted {
                if $0.estimated1RMKg != $1.estimated1RMKg { return $0.estimated1RMKg > $1.estimated1RMKg }
                return $0.reps > $1.reps
            }
            .prefix(max(0, limit))
            .map { $0 }
    }

    static func summarize(_ record: SessionRecord, topSetLimit: Int = 3) -> SessionSummary {
        let mins = durationMinutes(startedAt: record.startedAt, endedAt: record.endedAt)
        return SessionSummary(
            durationMinutes: mins,
            durationLabel: formatDuration(minutes: mins),
            totalSets: record.sets.count,
            totalVolumeKg: totalVolumeKg(sets: record.sets),
            topSets: topSets(in: record.sets, limit: topSetLimit)
        )
    }

    /// Keeps the best point per calendar day (a session logged or synced twice shows once). Chronological.
    static func onePerDay(_ points: [ExercisePoint], calendar: Calendar = .current) -> [ExercisePoint] {
        var byDay: [Date: ExercisePoint] = [:]
        for p in points {
            let day = calendar.startOfDay(for: p.date)
            let metric = { (x: ExercisePoint) in x.estimated1RMKg > 0 ? x.estimated1RMKg : Double(x.bestReps) }
            if let cur = byDay[day], metric(cur) >= metric(p) { continue }
            byDay[day] = p
        }
        return byDay.values.sorted { $0.date < $1.date }
    }

    static func exerciseHistory(for exerciseId: String, from records: [SessionRecord]) -> ExerciseHistory {
        let chronological = records.sorted { $0.endedAt < $1.endedAt }
        var runningBestMetric: Double = 0
        var points: [ExercisePoint] = []
        var bestLoad: Double = 0
        var bestE1RM: Double = 0
        var totalSets = 0

        for (idx, record) in chronological.enumerated() {
            let matching = record.sets.filter { $0.exerciseId == exerciseId }
            guard let best = matching.max(by: isBetterSet) else { continue }
            let e1rm = estimated1RM(loadKg: best.loadKg, reps: best.reps)
            let metric = e1rm > 0 ? e1rm : Double(best.reps)
            let isPR = metric > runningBestMetric
            if isPR { runningBestMetric = metric }

            bestLoad = max(bestLoad, best.loadKg)
            bestE1RM = max(bestE1RM, e1rm)
            totalSets += matching.count

            points.append(ExercisePoint(
                id: "\(exerciseId)-\(idx)-\(Int(record.endedAt.timeIntervalSince1970))",
                date: record.endedAt,
                bestLoadKg: best.loadKg,
                bestReps: best.reps,
                bestRpe: best.rpe,
                estimated1RMKg: e1rm,
                totalVolumeKg: totalVolumeKg(sets: matching),
                setCount: matching.count,
                isPR: isPR
            ))
        }

        return ExerciseHistory(
            exerciseId: exerciseId,
            points: points,
            bestLoadKg: bestLoad,
            bestE1RMKg: bestE1RM,
            totalSessions: points.count,
            totalSets: totalSets
        )
    }

    private static func isBetterSet(_ lhs: LoggedSet, _ rhs: LoggedSet) -> Bool {
        let lhsE1RM = estimated1RM(loadKg: lhs.loadKg, reps: lhs.reps)
        let rhsE1RM = estimated1RM(loadKg: rhs.loadKg, reps: rhs.reps)
        if lhsE1RM != rhsE1RM { return lhsE1RM < rhsE1RM }
        if lhs.loadKg != rhs.loadKg { return lhs.loadKg < rhs.loadKg }
        return lhs.reps < rhs.reps
    }
}
