import Foundation

/// What the Fuel and Streak widgets show (approved 18 Dec): today's calories and protein against targets, and
/// the weekly training streak. Saved by the app to the shared app group; amounts reset when the day changes.
public struct DailyWidgetSnapshot: Codable, Equatable, Sendable {
    public let day: Date
    public let kcalEaten: Int
    public let kcalTarget: Int
    public let proteinEatenG: Int
    public let proteinTargetG: Int
    public let streakWeeks: Int

    public init(day: Date, kcalEaten: Int, kcalTarget: Int, proteinEatenG: Int, proteinTargetG: Int, streakWeeks: Int) {
        self.day = day
        self.kcalEaten = kcalEaten
        self.kcalTarget = kcalTarget
        self.proteinEatenG = proteinEatenG
        self.proteinTargetG = proteinTargetG
        self.streakWeeks = streakWeeks
    }

    /// Eaten amounts only count on the day they were saved.
    public func eaten(on date: Date, calendar: Calendar = .current) -> (kcal: Int, protein: Int) {
        calendar.isDate(day, inSameDayAs: date) ? (kcalEaten, proteinEatenG) : (0, 0)
    }

    public static let placeholder = DailyWidgetSnapshot(day: .now, kcalEaten: 1240, kcalTarget: 2400,
                                                        proteinEatenG: 98, proteinTargetG: 160, streakWeeks: 3)
}

public enum DailyWidgetStore {
    public static let storageKey = "monolith.daily_widget_snapshot"

    public static func save(_ snapshot: DailyWidgetSnapshot, defaults: UserDefaults? = nil) {
        let store = defaults ?? UserDefaults(suiteName: WidgetSnapshotStore.suiteName) ?? .standard
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        store.set(data, forKey: storageKey)
    }

    public static func load(defaults: UserDefaults? = nil) -> DailyWidgetSnapshot? {
        let store = defaults ?? UserDefaults(suiteName: WidgetSnapshotStore.suiteName) ?? .standard
        guard let data = store.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(DailyWidgetSnapshot.self, from: data)
    }
}
