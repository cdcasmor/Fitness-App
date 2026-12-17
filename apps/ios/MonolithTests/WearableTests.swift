import Foundation
import Testing
@testable import Monolith

@Suite("D-57 Wearable", .serialized)
struct WearableTests {
    @Test func defaultsToAppleWatchAndRoundTrips() {
        let saved = UserDefaults.standard.string(forKey: Wearable.key)
        defer { UserDefaults.standard.set(saved, forKey: Wearable.key) }
        UserDefaults.standard.removeObject(forKey: Wearable.key)
        #expect(Wearable.current == .appleWatch)
        Wearable.current = .fitbit
        #expect(Wearable.current == .fitbit)
        #expect(!Wearable.fitbit.startsWorkoutOnDevice && Wearable.fitbit.dataArrivesLater)
        #expect(Wearable.appleWatch.startsWorkoutOnDevice && !Wearable.appleWatch.dataArrivesLater)
        #expect(Wearable.fitbitSyncCategories.contains("Heart rate variability"))
    }
}
