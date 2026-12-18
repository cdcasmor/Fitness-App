import DesignSystem
import SwiftUI
import WidgetKit

/// WidgetKit bundle: Today's workout, Fuel left, Streak (18 Dec) and the Active Session Live Activity (F8).
@main
struct MonolithWidgetsBundle: WidgetBundle {
    init() { MonoFonts.register() }

    var body: some Widget {
        TodayWorkoutWidget()
        FuelWidget()
        StreakWidget()
        WorkoutLiveActivity()
    }
}
