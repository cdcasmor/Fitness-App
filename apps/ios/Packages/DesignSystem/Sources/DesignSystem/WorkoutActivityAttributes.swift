import Foundation

#if canImport(ActivityKit) && os(iOS)
import ActivityKit

/// Shared ActivityKit attributes for an active workout Live Activity and Dynamic Island (F8).
public struct WorkoutActivityAttributes: ActivityAttributes, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var exerciseName: String
        public var currentSet: Int
        public var totalSets: Int
        public var targetSummary: String
        public var completedSets: Int
        public var totalSessionSets: Int
        public var restEndsAt: Date?
        /// M3: live heart rate in BPM (optional for backward compatibility).
        public var heartRate: Int?

        public init(
            exerciseName: String,
            currentSet: Int,
            totalSets: Int,
            targetSummary: String,
            completedSets: Int,
            totalSessionSets: Int,
            restEndsAt: Date?,
            heartRate: Int? = nil
        ) {
            self.exerciseName = exerciseName
            self.currentSet = currentSet
            self.totalSets = totalSets
            self.targetSummary = targetSummary
            self.completedSets = completedSets
            self.totalSessionSets = totalSessionSets
            self.restEndsAt = restEndsAt
            self.heartRate = heartRate
        }

        public var progress: Double {
            guard totalSessionSets > 0 else { return 0 }
            return min(max(Double(completedSets) / Double(totalSessionSets), 0), 1)
        }
    }

    public let sessionLabel: String

    public init(sessionLabel: String) {
        self.sessionLabel = sessionLabel
    }
}
#endif

/// Shared snapshot persisted for the Home Screen widget (F8: today's workout + readiness).
public struct TodayWorkoutSnapshot: Codable, Equatable, Sendable {
    public let sessionLabel: String
    public let goalLabel: String
    public let week: Int
    public let exerciseCount: Int
    public let completedThisWeek: Int
    public let daysPerWeek: Int
    public let readinessPercent: Int?
    public let updatedAt: Date
    /// Monday-first indices (0–6) of days trained this week; nil in snapshots saved by older builds.
    public let trainedDays: [Int]?
    /// First exercises of today's session ("Bench Press · 3 × 6–8").
    public let topExercises: [String]?

    public init(
        sessionLabel: String,
        goalLabel: String,
        week: Int,
        exerciseCount: Int,
        completedThisWeek: Int,
        daysPerWeek: Int,
        readinessPercent: Int?,
        updatedAt: Date = .now,
        trainedDays: [Int]? = nil,
        topExercises: [String]? = nil
    ) {
        self.sessionLabel = sessionLabel
        self.goalLabel = goalLabel
        self.week = week
        self.exerciseCount = exerciseCount
        self.completedThisWeek = completedThisWeek
        self.daysPerWeek = daysPerWeek
        self.readinessPercent = readinessPercent
        self.updatedAt = updatedAt
        self.trainedDays = trainedDays
        self.topExercises = topExercises
    }

    public static let placeholder = TodayWorkoutSnapshot(
        sessionLabel: "UPPER A",
        goalLabel: "Hypertrophy",
        week: 1,
        exerciseCount: 7,
        completedThisWeek: 2,
        daysPerWeek: 4,
        readinessPercent: 78,
        trainedDays: [0, 2],
        topExercises: ["Barbell Bench Press · 3 × 6–8", "Barbell Row · 3 × 6–8", "Incline DB Press · 3 × 8–12"]
    )
}

/// App-group-backed store with safe `.standard` fallback for simulator and unit tests.
public enum WidgetSnapshotStore {
    public static let suiteName = "group.com.cdcasmor.monolith"
    public static let storageKey = "monolith.today_workout_snapshot"

    public static func save(_ snapshot: TodayWorkoutSnapshot, defaults: UserDefaults? = nil) {
        let store = defaults ?? UserDefaults(suiteName: suiteName) ?? .standard
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        store.set(data, forKey: storageKey)
    }

    public static func load(defaults: UserDefaults? = nil) -> TodayWorkoutSnapshot {
        let store = defaults ?? UserDefaults(suiteName: suiteName) ?? .standard
        guard let data = store.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(TodayWorkoutSnapshot.self, from: data) else {
            return .placeholder
        }
        return decoded
    }
}
