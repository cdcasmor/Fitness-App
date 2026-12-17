import Foundation

/// L1: one-off sessions outside the active plan (yoga, mobility, conditioning…).
/// They are logged to history but never feed NSOD progression of the main program.
enum QuickSessionCatalog {
    static let items: [LibraryCatalog.ProtocolItem] = [
        item("quick_yoga", "YOGA FLOW 30", "MOBILITY · BREATH · BALANCE", 30, ["YOGA", "MOBILITY", "FLEXIBILITY"],
             "A calm full-body flow to restore range of motion and down-regulate after hard training.",
             ["5 min breathing + cat-cow", "15 min sun salutations + standing flow", "7 min hips + hamstrings", "3 min savasana"]),
        item("quick_mobility", "MOBILITY BLOCK 20", "HIPS · T-SPINE · SHOULDERS", 20, ["MOBILITY", "STRETCH", "RECOVERY"],
             "Targeted mobility for the joints heavy lifting stiffens most.",
             ["5 min 90/90 hips + couch stretch", "5 min thoracic rotations", "5 min shoulder CARs + wall slides", "5 min ankle rocks + deep squat hold"]),
        item("quick_hiit", "CONDITIONING 20", "INTERVALS · ENGINE", 20, ["CONDITIONING", "HIIT", "CARDIO"],
             "Short, sharp intervals on a bike, rower or run. Keep it hard but repeatable.",
             ["5 min easy warm-up", "10 × 30 s hard / 30 s easy", "5 min cool-down"]),
        item("quick_fullbody", "QUICK FULL BODY 25", "DUMBBELLS OR BODYWEIGHT", 25, ["FULL BODY", "STRENGTH", "CIRCUIT"],
             "A compact circuit for busy days: squat, push, hinge, pull, carry.",
             ["5 min warm-up", "4 rounds: goblet squat, push-up, RDL, row, carry", "3 min stretch"]),
        item("quick_core", "CORE 15", "ANTI-EXTENSION · ANTI-ROTATION", 15, ["CORE", "ABS"],
             "Trunk stability work that carries over to heavy lifts.",
             ["3 × dead bug 10/side", "3 × side plank 30 s/side", "3 × Pallof press 10/side", "2 × hollow hold 30 s"]),
        item("quick_recovery", "RECOVERY 15", "STRETCH · BREATHE · WALK", 15, ["RECOVERY", "STRETCH", "WALK"],
             "Low-intensity session for sore or low-readiness days.",
             ["5 min easy walk", "7 min full-body stretch", "3 min box breathing"]),
    ]

    private static func item(
        _ id: String, _ title: String, _ subtitle: String, _ minutes: Int,
        _ tags: [String], _ overview: String, _ blocks: [String]
    ) -> LibraryCatalog.ProtocolItem {
        LibraryCatalog.ProtocolItem(
            id: id, title: title, subtitle: subtitle, category: .quick,
            heroAsset: ActivityPhoto.forProtocolId(id)?.asset(or: MediaAssets.libraryTodayHero) ?? MediaAssets.libraryTodayHero,
            durationMinutes: minutes,
            tagSummary: "QUICK · \(minutes) MIN", muscleTags: tags, sessionIndex: nil,
            overview: overview, blocks: blocks
        )
    }
}
