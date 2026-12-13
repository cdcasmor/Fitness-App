import SwiftUI

/// W1: Minimal watchOS companion app for MONOLITH.
@main
struct MonolithWatchApp: App {
    @State private var store = WatchWorkoutStore()

    var body: some Scene {
        WindowGroup {
            WatchWorkoutView(store: store)
        }
    }
}
