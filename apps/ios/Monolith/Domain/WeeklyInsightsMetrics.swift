import Foundation

/// F-20: Deterministic 7-day training and nutrition metrics computed strictly from logged data.
/// Gemini NEVER invents or alters any of these numbers — it only writes the narrative summary.
enum WeeklyInsightsMetrics {
    struct PrEntry: Codable, Equatable, Identifiable, Sendable {
        var id: String { exerciseId }
        let exerciseId: String
        let name: String
        let e1rmKg: Double
    }

    struct Snapshot: Equatable, Sendable {
        let weekLabel: String
        let sessionsCompleted: Int
        let sessionsPlanned: Int
        let adherencePct: Int
        let totalVolumeKg: Double
        let priorVolumeKg: Double
        let volumeDeltaPct: Double?
        let averageRpe: Double?
        let nutritionOnTargetDays: Int
        let nutritionLoggedDays: Int
        let nutritionConsistencyPct: Int
        let avgKcal: Double
        let kcalTarget: Double
        let avgProteinG: Double
        let proteinTargetG: Double
        let prs: [PrEntry]

        var volumeDeltaLabel: String {
            guard let delta = volumeDeltaPct else { return "NEW BASELINE" }
            let sign = delta >= 0 ? "+" : ""
            return "\(sign)\(Format.kg(delta))% VS PRIOR 7D"
        }

        var fallbackNarrative: AiInsightsClient.Narrative {
            let headline = sessionsCompleted >= sessionsPlanned
                ? "Target cadence hit (\(sessionsCompleted)/\(sessionsPlanned) sessions)"
                : "\(sessionsCompleted) of \(sessionsPlanned) sessions logged this week"
            let volPart = totalVolumeKg > 0
                ? "Total tonnage reached \(Int(totalVolumeKg.rounded())) kg."
                : "Log your first session to start tracking weekly tonnage."
            let nutPart = kcalTarget > 0
                ? "Nutrition stayed on target \(nutritionOnTargetDays) of 7 days."
                : "Set daily calorie targets in Nutrition to track adherence."
            var bullets: [String] = []
            if let rpe = averageRpe { bullets.append("Average logged effort was RPE \(String(format: "%.1f", rpe)).") }
            if let topPr = prs.first { bullets.append("Top lift: \(topPr.name) at \(Format.kg(topPr.e1rmKg)) kg e1RM.") }
            if bullets.isEmpty { bullets.append("Complete sessions and log meals to unlock richer weekly trends.") }
            let focus = sessionsCompleted < sessionsPlanned
                ? "Aim to finish all \(sessionsPlanned) planned sessions next week."
                : "Keep your progression steady and protect recovery between heavy days."
            return .init(headline: headline, summary: "\(volPart) \(nutPart)", highlights: bullets, focusNextWeek: focus)
        }
    }

    struct FoodSample: Sendable {
        let loggedAt: Date
        let kcal: Int
        let proteinG: Double
    }

    @MainActor
    static func compute(profile: Profile, logs: [WorkoutLog], foodEntries: [FoodEntry], now: Date = .now) -> Snapshot {
        compute(
            weekLabel: "Week \(profile.week) of 6",
            daysPerWeek: profile.daysPerWeek,
            kcalTarget: profile.kcalTarget,
            proteinTargetG: profile.proteinTargetG,
            timeZone: profile.timeZone,
            sessions: logs.map(HistoryMetrics.SessionRecord.init(log:)),
            foods: foodEntries.map { .init(loggedAt: $0.loggedAt, kcal: $0.kcal, proteinG: $0.proteinG) },
            now: now
        )
    }

    static func compute(
        weekLabel: String,
        daysPerWeek: Int,
        kcalTarget: Int,
        proteinTargetG: Int,
        timeZone: TimeZone,
        sessions: [HistoryMetrics.SessionRecord],
        foods: [FoodSample],
        now: Date = .now
    ) -> Snapshot {
        let cal = NutritionDays.calendar(timeZone)
        let startCurrent = cal.date(byAdding: .day, value: -7, to: now) ?? now.addingTimeInterval(-7 * 86_400)
        let startPrior = cal.date(byAdding: .day, value: -14, to: now) ?? now.addingTimeInterval(-14 * 86_400)

        let currentLogs = sessions.filter { $0.endedAt >= startCurrent && $0.endedAt <= now }
        let priorLogs = sessions.filter { $0.endedAt >= startPrior && $0.endedAt < startCurrent }

        let totalVol = currentLogs.flatMap(\.sets).reduce(0.0) { $0 + $1.loadKg * Double($1.reps) }
        let priorVol = priorLogs.flatMap(\.sets).reduce(0.0) { $0 + $1.loadKg * Double($1.reps) }
        let deltaPct: Double? = priorVol > 0 ? (((totalVol - priorVol) / priorVol) * 1000).rounded() / 10 : nil

        let allSets = currentLogs.flatMap(\.sets)
        let avgRpe: Double? = allSets.isEmpty ? nil : ((allSets.reduce(0.0) { $0 + $1.rpe } / Double(allSets.count)) * 10).rounded() / 10

        var bestByExercise: [String: Double] = [:]
        for set in allSets {
            let est = HistoryMetrics.estimated1RM(loadKg: set.loadKg, reps: set.reps)
            if est > (bestByExercise[set.exerciseId] ?? 0) { bestByExercise[set.exerciseId] = est }
        }
        let prs = bestByExercise
            .sorted { $0.value > $1.value }
            .prefix(3)
            .map { PrEntry(exerciseId: $0.key, name: ExerciseCatalog.exercise($0.key)?.name ?? $0.key, e1rmKg: ($0.value * 10).rounded() / 10) }

        let foodPairs = foods.map { ($0.loggedAt, $0.kcal) }
        var loggedDays = 0
        var onTargetDays = 0
        var kcalSum = 0
        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: -offset, to: now) else { continue }
            let dayKcal = NutritionDays.kcal(on: day, entries: foodPairs, tz: timeZone)
            if dayKcal > 0 { loggedDays += 1; kcalSum += dayKcal }
            if NutritionDays.intensity(kcal: dayKcal, target: kcalTarget) == .onTarget { onTargetDays += 1 }
        }
        let recentFoods = foods.filter { $0.loggedAt >= startCurrent && $0.loggedAt <= now }
        let proteinSum = recentFoods.reduce(0.0) { $0 + $1.proteinG }
        let denom = max(1, loggedDays)
        let planned = max(1, daysPerWeek)

        return Snapshot(
            weekLabel: weekLabel,
            sessionsCompleted: currentLogs.count,
            sessionsPlanned: planned,
            adherencePct: min(200, Int((Double(currentLogs.count) / Double(planned) * 100).rounded())),
            totalVolumeKg: totalVol.rounded(),
            priorVolumeKg: priorVol.rounded(),
            volumeDeltaPct: deltaPct,
            averageRpe: avgRpe,
            nutritionOnTargetDays: onTargetDays,
            nutritionLoggedDays: loggedDays,
            nutritionConsistencyPct: Int((Double(onTargetDays) / 7.0 * 100).rounded()),
            avgKcal: loggedDays > 0 ? Double(kcalSum) / Double(denom) : 0,
            kcalTarget: Double(kcalTarget),
            avgProteinG: loggedDays > 0 ? proteinSum / Double(denom) : 0,
            proteinTargetG: Double(proteinTargetG),
            prs: prs
        )
    }
}
