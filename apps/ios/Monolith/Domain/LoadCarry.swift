import Foundation
import SwiftData

/// Fills today's blank weights from what the lifter has already done (D-78, owner 22 Dec). NSOD saves each
/// target on next week's copy of a session, so a session that comes round twice in a week, or a lift done in
/// another session or an earlier program, used to start empty. NSOD still owns every number: this only finds
/// the right starting point, asks NSOD, and offline shows last time's numbers unchanged.
@MainActor
enum LoadCarry {
    /// The last time a lift was done.
    struct Past: Equatable, Sendable {
        let label: String
        let date: Date
        let performance: SessionSummary.Performance
    }

    /// Older than this is not a fair guide to today.
    nonisolated static let maxAgeDays = 120

    /// Latest session with this lift in a comparable rep range; heavy triples say little about sets of ten.
    nonisolated static func past(_ exerciseId: String, repMin: Int, records: [HistoryMetrics.SessionRecord], now: Date) -> Past? {
        all(exerciseId, records: records, now: now).first { $0.performance.reps >= repMin - 1 }
    }

    /// Every session with this lift, newest first.
    nonisolated static func all(_ exerciseId: String, records: [HistoryMetrics.SessionRecord], now: Date) -> [Past] {
        let oldest = now.addingTimeInterval(-Double(maxAgeDays) * 86_400)
        return records.filter { $0.startedAt >= oldest && $0.startedAt <= now }
            .sorted { $0.startedAt > $1.startedAt }
            .compactMap { r in
                SessionSummary.performance(of: r.sets.filter { $0.exerciseId == exerciseId && $0.reps > 0 })
                    .map { Past(label: r.label, date: r.startedAt, performance: $0) }
            }
    }

    /// Fills what can be filled for these slots. Safe to call every time a workout opens.
    static func fill(_ slots: [PlannedExercise], logs: [WorkoutLog], weekStart: Date?, in context: ModelContext,
                     profile: Profile, client: any NsodServicing = NsodClient(), now: Date = .now) async {
        carryRepeats(slots, logs: logs, weekStart: weekStart, in: context)
        let records = logs.map(HistoryMetrics.SessionRecord.init(log:))
        var groups: [Bool: [(slot: PlannedExercise, last: NsodClient.Last)]] = [:]
        for slot in slots where slot.loadKg <= 0 {
            guard let exercise = slot.exercise,
                  let p = past(slot.exerciseId, repMin: slot.repMin, records: records, now: now)?.performance, p.loadKg > 0 else { continue }
            groups[p.avgRpe >= 9.5, default: []].append((slot, NsodClient.Last(
                exerciseId: slot.exerciseId, sets: slot.sets, reps: p.reps, loadKg: p.loadKg, avgRpe: min(10, max(1, p.avgRpe)),
                repMin: slot.repMin, repMax: slot.repMax, rpeTarget: slot.rpeTarget, block: slot.block,
                equipment: exercise.equipment.rawValue)))
        }
        for (_, group) in groups {
            guard let week = group.first?.slot.weekNumber else { continue }
            let ctx = NsodClient.Context(experience: profile.experienceRaw, weekInMeso: week,
                                         isDeloadWeek: week == ProgramTemplate.totalWeeks, prevTooHard: false)
            guard let targets = try? await client.next(context: ctx, items: group.map(\.last)), targets.count == group.count else { continue }
            // Still blank: the workout may have started (and used last time's numbers) while NSOD answered.
            for ((slot, last), target) in zip(group, targets) where slot.loadKg <= 0 {
                ProgramStore.apply(target: target, sets: slot.sets, prevTooHard: last.avgRpe >= 9.5, jointPain: false, to: slot)
            }
        }
        try? context.save()
    }

    /// The same session a second time in one week: its new target was saved on next week's copy, so use that.
    /// Not around the deload, where next week's copy is deliberately lighter (or a new block).
    static func carryRepeats(_ slots: [PlannedExercise], logs: [WorkoutLog], weekStart: Date?, in context: ModelContext) {
        guard let weekStart else { return }
        for slot in slots where slot.weekNumber < ProgramTemplate.totalWeeks - 1 {
            let repeated = logs.contains {
                $0.startedAt >= weekStart && $0.weekNumber == slot.weekNumber && $0.sessionIndex == slot.sessionIndex
                    && $0.sets.contains { $0.exerciseId == slot.exerciseId }
            }
            guard repeated,
                  let next = ProgramStore.slot(week: slot.weekNumber + 1, sessionIndex: slot.sessionIndex, order: slot.order, in: context),
                  next.exerciseId == slot.exerciseId, next.loadKg > 0,
                  next.loadKg != slot.loadKg || next.repsTarget != slot.repsTarget else { continue }
            slot.loadKg = next.loadKg
            slot.repsTarget = next.repsTarget
            slot.reason = next.reason
            slot.prevTooHard = next.prevTooHard
            slot.syncPlannedSets()
        }
    }

    /// Offline or still waiting when the workout starts: last time's weight and reps, unchanged.
    static func fallback(_ slots: [PlannedExercise], logs: [WorkoutLog], now: Date = .now) {
        let records = logs.map(HistoryMetrics.SessionRecord.init(log:))
        for slot in slots where slot.loadKg <= 0 {
            guard let p = past(slot.exerciseId, repMin: slot.repMin, records: records, now: now)?.performance, p.loadKg > 0 else { continue }
            slot.loadKg = p.loadKg
            slot.repsTarget = min(max(p.reps, slot.repMin), slot.repMax)
            slot.reason = "Same as last time. The next target comes after this workout."
            slot.syncPlannedSets()
        }
    }

    /// "Last time (Mon 21 Dec, Upper A): 80 kg × 8 at RPE 8": where a suggestion comes from.
    static func sourceNote(for slot: PlannedExercise, records: [HistoryMetrics.SessionRecord], units: Units, now: Date = .now) -> String? {
        let every = all(slot.exerciseId, records: records, now: now)
        guard let shown = past(slot.exerciseId, repMin: slot.repMin, records: records, now: now) ?? every.first,
              shown.performance.loadKg > 0 else { return nil }
        let p = shown.performance
        let load = "\(WeightDisplay.formatFromKg(p.loadKg, units: units)) \(units == .metric ? "kg" : "lb")"
        let day = shown.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        let base = "Last time (\(day), \(shown.label)): \(load) × \(p.reps) at RPE \(Format.kg(p.avgRpe))"
        guard p.reps < slot.repMin - 1 else { return base }
        return base + ". Go lighter for \(slot.repMin)–\(slot.repMax) reps."
    }
}
