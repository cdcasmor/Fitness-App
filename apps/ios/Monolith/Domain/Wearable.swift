import Foundation

/// Which wearable feeds Apple Health for this athlete (D-57). Apple Watch is driven directly
/// (workout started on the watch, live heart rate). A Fitbit (e.g. Fitbit Air) reaches MONOLITH
/// through the Google Health app's Apple Health sync, so its data arrives after Google Health syncs.
enum Wearable: String, CaseIterable, Identifiable, Sendable {
    case appleWatch, fitbit, none

    static let key = "monolith.wearable"

    static var current: Wearable {
        get { Wearable(rawValue: UserDefaults.standard.string(forKey: key) ?? "") ?? .appleWatch }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appleWatch: "Apple Watch"
        case .fitbit: "Fitbit (via Google Health)"
        case .none: "No wearable"
        }
    }

    /// MONOLITH can start the workout on the device itself.
    var startsWorkoutOnDevice: Bool { self == .appleWatch }

    /// Heart rate and calories may arrive after the workout summary is shown.
    var dataArrivesLater: Bool { self == .fitbit }

    /// Google Health → Apple Health categories readiness and workout stats need.
    static let fitbitSyncCategories = [
        "Sleep", "Heart rate variability", "Resting heart rate", "Heart rate",
        "Steps", "Active energy", "Workouts",
    ]
}
