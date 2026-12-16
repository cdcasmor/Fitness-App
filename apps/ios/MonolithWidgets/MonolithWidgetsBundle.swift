import DesignSystem
import SwiftUI
import WidgetKit

/// WidgetKit bundle exposing the Home Screen widget and Active Session Live Activity (F8).
@main
struct MonolithWidgetsBundle: WidgetBundle {
    init() { MonoFonts.register() }

    var body: some Widget {
        TodayWorkoutWidget()
        WorkoutLiveActivity()
    }
}
