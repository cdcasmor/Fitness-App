import Foundation

/// F-20: Deterministic 7-day training and nutrition metrics computed strictly from logged data.
/// Gemini NEVER invents or alters any of these numbers — it only writes the narrative summary.
enum WeeklyInsightsMetrics {
    struct PrEntry: Codable, Equatable, Identifiable, Sendable {
        var id: String { exerciseId }
        let exerciseId: String
        let name: String
        let e1rmKg: Double
        /// Change vs the last earlier session with this lift; nil the first time (or from an older server).
        var changeKg: Double? = nil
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
        /// Sets at RPE 7+ this week and the 7 days before (WeeklyLiftProgress).
        var hardSets = 0
        var priorHardSets: Int? = nil
        /// Lifts that beat their previous best e1RM, out of lifts done before.
        var liftsImproved = 0
        var liftsCompared = 0
        /// The week is still running, and how many of its days have started (D-77).
        var inProgress = false
        var days = 7
        var dropped = 0

        var hardSetsDeltaLabel: String {
            guard let prior = priorHardSets, prior > 0 else { return "SETS AT RPE 7+" }
            let d = hardSets - prior
            let when = inProgress ? "LAST WEEK BY NOW" : "LAST WEEK"
            return d == 0 ? "SAME AS \(when)" : "\(d > 0 ? "+" : "")\(d) VS \(when)"
        }

        var liftsImprovedLabel: String? {
            liftsCompared > 0 ? "\(liftsImproved) of \(liftsCompared) lifts improved" : nil
        }

        var volumeDeltaLabel: String {
            guard let delta = volumeDeltaPct else { return "NEW BASELINE" }
            let sign = delta >= 0 ? "+" : ""
            return "\(sign)\(Format.kg(delta))% VS PRIOR 7D"
        }

        var fallbackNarrative: AiInsightsClient.Narrative {
            let headline = sessionsCompleted >= sessionsPlanned
                ? "Target cadence hit (\(sessionsCompleted)/\(sessionsPlanned) sessions)"
                : inProgress ? "\(sessionsCompleted) of \(sessionsPlanned) sessions so far"
                : "\(sessionsCompleted) of \(sessionsPlanned) sessions logged" + (dropped > 0 ? ", \(dropped) dropped" : " this week")
            let volPart = hardSets > 0
                ? "\(hardSets) hard sets this week\(liftsImprovedLabel.map { "; \($0.lowercased())" } ?? "")."
                : "Log your first session to start tracking hard sets."
            let nutPart = kcalTarget > 0
                ? "Nutrition stayed on target \(nutritionOnTargetDays) of \(days) days."
                : "Set daily calorie targets in Nutrition to track adherence."
            var bullets: [String] = []
            if let rpe = averageRpe { bullets.append("Average logged effort was RPE \(String(format: "%.1f", rpe)).") }
            if let up = prs.filter({ ($0.changeKg ?? 0) >= WeeklyLiftProgress.noiseKg }).max(by: { ($0.changeKg ?? 0) < ($1.changeKg ?? 0) }),
               let change = up.changeKg {
                bullets.append("Biggest jump: \(up.name), +\(Format.kg(change)) kg estimated 1RM.")
            } else if let topPr = prs.first {
                bullets.append("Top lift: \(topPr.name) at \(Format.kg(topPr.e1rmKg)) kg estimated 1RM.")
            }
            if bullets.isEmpty { bullets.append("Complete sessions and log meals to unlock richer weekly trends.") }
            let left = max(0, sessionsPlanned - sessionsCompleted - dropped)
            let focus = inProgress && left > 0
                ? "\(left) session\(left == 1 ? "" : "s") left this week."
                : sessionsCompleted < sessionsPlanned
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
        if let week = ScheduleStore.shared.week(for: profile) {
            return compute(schedule: week, profile: profile, logs: logs, foodEntries: foodEntries, now: now)
        }
        return compute(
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
        now: Date = .now,
        window: Window? = nil
    ) -> Snapshot {
        let cal = NutritionDays.calendar(timeZone)
        let startCurrent = window?.start ?? cal.date(byAdding: .day, value: -7, to: now) ?? now.addingTimeInterval(-7 * 86_400)
        let startPrior = cal.date(byAdding: .day, value: -7, to: startCurrent) ?? startCurrent.addingTimeInterval(-7 * 86_400)
        // A running week is compared with the same point last week, not with a whole week.
        let endPrior = window?.inProgress == true ? min(startCurrent, startPrior.addingTimeInterval(now.timeIntervalSince(startCurrent))) : startCurrent

        let currentLogs = sessions.filter { $0.endedAt >= startCurrent && $0.endedAt <= now }
        let priorLogs = sessions.filter { $0.endedAt >= startPrior && $0.endedAt < endPrior }

        let totalVol = currentLogs.flatMap(\.sets).reduce(0.0) { $0 + $1.loadKg * Double($1.reps) }
        let priorVol = priorLogs.flatMap(\.sets).reduce(0.0) { $0 + $1.loadKg * Double($1.reps) }
        let deltaPct: Double? = priorVol > 0 ? (((totalVol - priorVol) / priorVol) * 1000).rounded() / 10 : nil

        let allSets = currentLogs.flatMap(\.sets)
        let avgRpe: Double? = allSets.isEmpty ? nil : ((allSets.reduce(0.0) { $0 + $1.rpe } / Double(allSets.count)) * 10).rounded() / 10

        let earlierLogs = sessions.filter { $0.endedAt < startCurrent }
        let liftChanges = WeeklyLiftProgress.changes(current: currentLogs, earlier: earlierLogs)
        let improved = WeeklyLiftProgress.improved(liftChanges)
        let prs = liftChanges.prefix(6).map {
            PrEntry(exerciseId: $0.exerciseId, name: ExerciseCatalog.exercise($0.exerciseId)?.name ?? $0.exerciseId,
                    e1rmKg: ($0.bestE1rmKg * 10).rounded() / 10, changeKg: $0.changeKg)
        }
        let priorSets = priorLogs.flatMap(\.sets)

        let foodPairs = foods.map { ($0.loggedAt, $0.kcal) }
        var loggedDays = 0
        var onTargetDays = 0
        var kcalSum = 0
        let days = window?.days ?? 7
        for offset in 0..<days {
            guard let day = cal.date(byAdding: .day, value: -offset, to: now) else { continue }
            let dayKcal = NutritionDays.kcal(on: day, entries: foodPairs, tz: timeZone)
            if dayKcal > 0 { loggedDays += 1; kcalSum += dayKcal }
            if NutritionDays.intensity(kcal: dayKcal, target: kcalTarget) == .onTarget { onTargetDays += 1 }
        }
        let recentFoods = foods.filter { $0.loggedAt >= startCurrent && $0.loggedAt <= now }
        let proteinSum = recentFoods.reduce(0.0) { $0 + $1.proteinG }
        let denom = max(1, loggedDays)
        let planned = max(1, daysPerWeek)
        let completed = window?.sessionsDone ?? currentLogs.count

        return Snapshot(
            weekLabel: weekLabel,
            sessionsCompleted: completed,
            sessionsPlanned: planned,
            adherencePct: min(200, Int((Double(completed) / Double(planned) * 100).rounded())),
            totalVolumeKg: totalVol.rounded(),
            priorVolumeKg: priorVol.rounded(),
            volumeDeltaPct: deltaPct,
            averageRpe: avgRpe,
            nutritionOnTargetDays: onTargetDays,
            nutritionLoggedDays: loggedDays,
            nutritionConsistencyPct: Int((Double(onTargetDays) / Double(days) * 100).rounded()),
            avgKcal: loggedDays > 0 ? Double(kcalSum) / Double(denom) : 0,
            kcalTarget: Double(kcalTarget),
            avgProteinG: loggedDays > 0 ? proteinSum / Double(denom) : 0,
            proteinTargetG: Double(proteinTargetG),
            prs: Array(prs),
            hardSets: WeeklyLiftProgress.hardSets(allSets),
            priorHardSets: priorLogs.isEmpty ? nil : WeeklyLiftProgress.hardSets(priorSets),
            liftsImproved: improved.improved,
            liftsCompared: improved.compared,
            inProgress: window?.inProgress ?? false,
            days: days,
            dropped: window?.dropped ?? 0
        )
    }
}
