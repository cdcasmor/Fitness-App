import Foundation

/// "How you did vs the plan" for the workout summary (Cesar, 16 Dec): sets done vs planned,
/// extra sets, skipped exercises, effort vs target RPE, and one plain-language verdict.
enum PlanComparison {
    struct Exercise: Equatable { let name: String; let plannedSets: Int; let doneSets: Int; let targetRpe: Double; let avgRpe: Double?; let skipped: Bool }

    struct Report: Equatable {
        let plannedSets: Int
        let doneSets: Int
        let extraSets: Int
        let missedSets: Int
        let skipped: [String]
        let avgRpe: Double?
        let targetRpe: Double
        let verdict: String
        let notes: [String]
    }

    static func report(_ items: [Exercise]) -> Report {
        let planned = items.reduce(0) { $0 + $1.plannedSets }
        let done = items.reduce(0) { $0 + $1.doneSets }
        let extra = items.reduce(0) { $0 + max(0, $1.doneSets - $1.plannedSets) }
        let missed = items.filter { !$0.skipped }.reduce(0) { $0 + max(0, $1.plannedSets - $1.doneSets) }
        let skipped = items.filter(\.skipped).map(\.name)
        let rated = items.compactMap { e in e.avgRpe.map { ($0, e.doneSets) } }
        let weight = rated.reduce(0) { $0 + $1.1 }
        let avg = weight > 0 ? rated.reduce(0.0) { $0 + $1.0 * Double($1.1) } / Double(weight) : nil
        let target = items.isEmpty ? 8 : items.reduce(0.0) { $0 + $1.targetRpe } / Double(items.count)

        var notes: [String] = []
        if extra > 0 { notes.append("You added \(extra) set\(extra == 1 ? "" : "s") beyond the plan.") }
        if missed > 0 { notes.append("\(missed) planned set\(missed == 1 ? "" : "s") not done.") }
        if !skipped.isEmpty { notes.append("Skipped: \(skipped.joined(separator: ", ")).") }
        if let avg {
            let diff = avg - target
            if diff <= -1 { notes.append(String(format: "Effort ran easy (RPE %.1f vs %.1f target) — next session's weights go up.", avg, target)) }
            else if diff >= 1 { notes.append(String(format: "Effort ran hard (RPE %.1f vs %.1f target) — watch recovery.", avg, target)) }
            else { notes.append(String(format: "Effort on target (RPE %.1f vs %.1f).", avg, target)) }
        }

        let completion = planned > 0 ? Double(done) / Double(planned) : 0
        let verdict: String
        switch completion {
        case 1.1...: verdict = "Above plan"
        case 0.9..<1.1: verdict = skipped.isEmpty ? "On plan" : "On plan, with swaps"
        case 0.6..<0.9: verdict = "Most of the plan"
        default: verdict = "Short session"
        }
        return Report(plannedSets: planned, doneSets: done, extraSets: extra, missedSets: missed, skipped: skipped,
                      avgRpe: avg, targetRpe: target, verdict: verdict, notes: notes)
    }
}

extension PlanComparison {
    @MainActor
    static func report(for model: ActiveSessionModel) -> Report {
        report(model.exercises.map { d in
            let done = d.sets.filter(\.done)
            return Exercise(name: ExerciseCatalog.exercise(d.exerciseId)?.name ?? d.exerciseId,
                            plannedSets: d.effectiveTarget, doneSets: done.count, targetRpe: d.planned.rpeTarget,
                            avgRpe: done.isEmpty ? nil : done.map(\.rpe).reduce(0, +) / Double(done.count), skipped: d.skipped)
        })
    }
}
