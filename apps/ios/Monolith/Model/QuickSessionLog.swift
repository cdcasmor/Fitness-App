import Foundation
import SwiftData

/// L1: a completed one-off session (yoga, mobility, conditioning, standalone cardio).
/// Shown in history; never used by NSOD.
@Model
final class QuickSessionLog {
    var protocolId: String = ""
    var title: String = ""
    var category: String = ""
    var startedAt: Date = Date.now
    var durationMinutes: Int = 0
    var rpe: Double = 0
    var completedBlocks: Int = 0
    var totalBlocks: Int = 0

    init(protocolId: String, title: String, category: String, startedAt: Date,
         durationMinutes: Int, rpe: Double, completedBlocks: Int, totalBlocks: Int) {
        self.protocolId = protocolId
        self.title = title
        self.category = category
        self.startedAt = startedAt
        self.durationMinutes = durationMinutes
        self.rpe = rpe
        self.completedBlocks = completedBlocks
        self.totalBlocks = totalBlocks
    }
}
