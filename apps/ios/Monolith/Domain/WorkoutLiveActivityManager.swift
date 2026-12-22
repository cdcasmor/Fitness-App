import DesignSystem
import Foundation
#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif
#if canImport(WidgetKit)
import WidgetKit
#endif

/// Manages the Active Session Live Activity (Lock Screen + Dynamic Island) and Home Screen widget snapshot (F8).
@MainActor
enum WorkoutLiveActivityManager {
    #if canImport(ActivityKit) && os(iOS)
    /// Builds a Live Activity `ContentState` from the current `ActiveSessionModel`.
    static func makeState(
        from model: ActiveSessionModel,
        expandedExerciseId: UUID?,
        restEnds: Date?
    ) -> WorkoutActivityAttributes.ContentState {
        let totalSessionSets = model.totalSets
        let activeDraft = model.exercises.first { $0.id == expandedExerciseId }
            ?? model.exercises.first { !$0.sets.allSatisfy(\.done) }
            ?? model.exercises.first

        guard let draft = activeDraft else {
            return .init(
                exerciseName: model.label,
                currentSet: 0,
                totalSets: 0,
                targetSummary: "Session active",
                completedSets: model.completedSets,
                totalSessionSets: totalSessionSets,
                restEndsAt: restEnds,
                heartRate: (WatchSessionBridge.shared.heartRate ?? HealthService.shared.liveHeartRate).map { Int($0.rounded()) }
            )
        }

        let exercise = ExerciseCatalog.exercise(draft.exerciseId)
        let name = exercise?.name ?? draft.exerciseId
        let doneInExercise = draft.sets.filter(\.done).count
        let setDraft = draft.sets.first(where: { !$0.done }) ?? draft.sets.last
        let repsText = setDraft?.reps ?? "\(draft.planned.repsTarget)"
        let summary = Self.targetSummary(
            loadText: setDraft?.load,
            repsText: repsText,
            equipment: exercise?.equipment,
            units: model.units
        )

        return .init(
            exerciseName: name,
            currentSet: min(doneInExercise + 1, max(1, draft.sets.count)),
            totalSets: draft.sets.count,
            targetSummary: summary,
            completedSets: model.completedSets,
            totalSessionSets: totalSessionSets,
            restEndsAt: restEnds,
            heartRate: (WatchSessionBridge.shared.heartRate ?? HealthService.shared.liveHeartRate).map { Int($0.rounded()) }
        )
    }

    /// Formats the Live Activity load × reps summary; never labels a weighted exercise as "Bodyweight".
    nonisolated static func targetSummary(
        loadText: String?,
        repsText: String,
        equipment: Equipment?,
        units: Units = .metric
    ) -> String {
        let unitShort = WeightDisplay.shortLabel(units)
        let cleaned = (loadText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        if let value = Double(cleaned), value > 0 {
            return "\(Format.kg(value)) \(unitShort) × \(repsText)"
        }
        if equipment == .bodyweight {
            return "Bodyweight × \(repsText)"
        }
        return "— \(unitShort) × \(repsText)"
    }

    static func start(sessionLabel: String, state: WorkoutActivityAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = WorkoutActivityAttributes(sessionLabel: sessionLabel)
        let content = ActivityContent(state: state, staleDate: staleDate(for: state))
        Task.detached {
            for activity in Activity<WorkoutActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            _ = try? Activity<WorkoutActivityAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        }
    }

    static func update(state: WorkoutActivityAttributes.ContentState) {
        let content = ActivityContent(state: state, staleDate: staleDate(for: state))
        Task.detached {
            for activity in Activity<WorkoutActivityAttributes>.activities {
                await activity.update(content)
            }
        }
    }

    /// A Live Activity nobody has updated for 20 minutes past its rest timer shows as stale (greyed, no buttons),
    /// so a forgotten workout never looks live on the Lock Screen.
    nonisolated static func staleDate(for state: WorkoutActivityAttributes.ContentState, now: Date = .now) -> Date {
        max(state.restEndsAt ?? now, now).addingTimeInterval(20 * 60)
    }

    /// Ends any Live Activity left behind with no workout to drive it (app closed mid-workout, then discarded,
    /// or killed). Runs at launch, when the app becomes active, and when a Lock Screen button finds no workout.
    @MainActor
    static func endIfOrphaned() {
        guard ActiveSessionStore.shared.load() == nil else { return }
        end()
    }

    static func end() {
        Task.detached {
            for activity in Activity<WorkoutActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
    #endif

    /// Persists today's workout snapshot and refreshes Home Screen widgets.
    static func syncHomeWidget(profile: Profile, logDates: [Date] = [], readiness: Int? = nil) {
        let todayIndex = profile.completedSessions % ProgramSchedule.count
        let session = ProgramSchedule.session(todayIndex)
        let trained = GreetingHeader.trainedDays(logDates)
        let top = session.exerciseIds.prefix(3).enumerated().compactMap { i, id -> String? in
            guard let ex = ExerciseCatalog.exercise(id) else { return nil }
            let block = session.block(at: i)
            let r = ProgramTemplate.repRange(block: block)
            return "\(ex.name) · \(ProgramTemplate.sets(block: block)) × \(r.lowerBound)–\(r.upperBound)"
        }
        let snapshot = TodayWorkoutSnapshot(
            sessionLabel: session.label,
            goalLabel: profile.goal.label.capitalized,
            week: profile.trainingWeek,
            exerciseCount: session.exerciseIds.count,
            completedThisWeek: ScheduleStore.shared.week(for: profile)?.done.count ?? trained.count,
            daysPerWeek: profile.daysPerWeek,
            readinessPercent: readiness,
            trainedDays: trained.sorted(),
            topExercises: top
        )
        WidgetSnapshotStore.save(snapshot)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
