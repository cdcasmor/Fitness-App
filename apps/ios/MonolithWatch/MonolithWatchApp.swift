import HealthKit
import SwiftUI
import WatchKit

/// W1: watchOS companion. Starts a real workout when the iPhone launches one (startWatchApp).
@main
struct MonolithWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var appDelegate
    @State private var store = WatchWorkoutStore()

    var body: some Scene {
        WindowGroup {
            WatchWorkoutView(store: store)
        }
    }
}

final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        Task { @MainActor in await WatchWorkoutSession.shared.start(workoutConfiguration) }
    }
}
