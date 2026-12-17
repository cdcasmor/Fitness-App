import Foundation

/// R4-1: whole workouts that can replace (or be added to) today's planned session.
/// Timings are deterministic data; they never touch NSOD strength numbers.
enum AlternativesCatalog {
    typealias Block = LibraryCatalog.TimedBlock

    static func rounds(_ n: Int, work: Int, rest: Int, _ name: (Int) -> String) -> [Block] {
        (1...n).flatMap { i in
            [Block(name: name(i), seconds: work)] + (i < n && rest > 0 ? [Block(name: "Rest", seconds: rest, isRest: true)] : [])
        }
    }

    static let warm = Block(name: "Warm-up", seconds: 300)
    static let cool = Block(name: "Cool-down", seconds: 180)
    static let combos = ["Jab–cross", "Jab–cross–hook", "Slip–cross–hook", "Double jab–cross", "Uppercut–hook–cross", "Freestyle"]

    static let items: [LibraryCatalog.ProtocolItem] = [
        alt("alt_boxing", "BOXING ROUNDS", "BAG OR SHADOW · 6 ROUNDS", .endurance, ["BOXING", "CONDITIONING", "CARDIO"],
            "Six 3-minute rounds with a combo focus each round. Bag or shadowboxing.",
            [warm] + rounds(6, work: 180, rest: 60) { "Round \($0) · \(combos[($0 - 1) % combos.count])" } + [cool]),
        alt("alt_hiit", "HIIT 25", "EMOM-STYLE INTERVALS", .endurance, ["HIIT", "CONDITIONING", "CARDIO"],
            "40 s hard / 20 s easy for 12 rounds. Bike, rower, burpees or kettlebell swings.",
            [warm] + rounds(12, work: 40, rest: 20) { "Interval \($0)" } + [cool]),
        alt("alt_hyrox", "HYROX ENGINE", "RUN + STATIONS", .endurance, ["HYROX", "RUNNING", "CONDITIONING"],
            "Run 1 km then a station, four times: wall balls, lunges, row, sled-style push.",
            [warm] + ["Wall balls", "Walking lunges", "Row 500 m", "Sled / heavy push"].enumerated().flatMap { i, st in
                [Block(name: "Run 1 km · \(i + 1)/4", seconds: 330), Block(name: st, seconds: 180)] } + [cool]),
        alt("alt_run_easy", "EASY RUN 35", "ZONE 2 · CONVERSATIONAL", .endurance, ["RUNNING", "ZONE 2", "CARDIO"],
            "Steady conversational pace to build your aerobic base.",
            [warm, Block(name: "Easy run · Zone 2", seconds: 1500), cool]),
        alt("alt_run_intervals", "RUN INTERVALS", "6 × 3 MIN · THRESHOLD", .endurance, ["RUNNING", "INTERVALS", "CARDIO"],
            "Six 3-minute efforts at comfortably hard pace with 90 s jog recoveries.",
            [warm] + rounds(6, work: 180, rest: 90) { "Rep \($0) · threshold" } + [cool]),
        alt("alt_cycle", "RIDE 40", "ZONE 2 + SURGES", .endurance, ["CYCLING", "CARDIO"],
            "Steady ride with 5 × 1-minute surges.",
            [warm] + rounds(5, work: 240, rest: 60) { "Steady block \($0)" }.map { $0.isRest ? Block(name: "Surge — hard", seconds: 60) : $0 } + [cool]),
        alt("alt_row", "ROW 30", "500 M REPEATS", .endurance, ["ROWING", "CARDIO"],
            "Five 500 m pieces (about 2 min) with 2 min easy paddling between.",
            [warm] + rounds(5, work: 120, rest: 120) { "500 m · piece \($0)" } + [cool]),
        alt("alt_swim", "SWIM 30", "TECHNIQUE + ENDURANCE", .endurance, ["SWIMMING", "CARDIO"],
            "Drills, then steady 100 m repeats.",
            [Block(name: "Easy swim warm-up", seconds: 300), Block(name: "Drills", seconds: 300)]
                + rounds(8, work: 120, rest: 30) { "100 m · \($0)" } + [cool]),
        alt("alt_pilates", "PILATES 30", "CORE · CONTROL · ALIGNMENT", .quick, ["PILATES", "CORE", "MOBILITY"],
            "Mat flow for trunk control and alignment.",
            [Block(name: "Breathing + imprint", seconds: 180), Block(name: "Hundred + roll-ups", seconds: 360),
             Block(name: "Single-leg series", seconds: 480), Block(name: "Side-lying series", seconds: 420),
             Block(name: "Swimming + stretch", seconds: 360)]),
        alt("alt_calisthenics", "CALISTHENICS", "PULL · PUSH · LEGS · CORE", .strength, ["CALISTHENICS", "BODYWEIGHT", "STRENGTH"],
            "Four circuits: pull-ups, push-ups, split squats, hanging knee raises.",
            [warm] + rounds(4, work: 360, rest: 90) { "Circuit \($0)" } + [cool]),
        alt("alt_kettlebell", "KETTLEBELL 30", "SWINGS · GOBLET · PRESS", .strength, ["KETTLEBELL", "STRENGTH", "CONDITIONING"],
            "EMOM ladder: swings, goblet squats, presses, rows.",
            [warm] + rounds(16, work: 60, rest: 0) { ["Swings ×15", "Goblet squat ×10", "Press ×6/side", "Row ×8/side"][($0 - 1) % 4] } + [cool]),
    ]

    private static func alt(
        _ id: String, _ title: String, _ subtitle: String, _ category: LibraryCatalog.Filter,
        _ tags: [String], _ overview: String, _ blocks: [Block]
    ) -> LibraryCatalog.ProtocolItem {
        let minutes = max(1, blocks.reduce(0) { $0 + $1.seconds } / 60)
        return LibraryCatalog.ProtocolItem(
            id: id, title: title, subtitle: subtitle, category: category,
            heroAsset: ActivityPhoto.forProtocolId(id)?.asset(or: MediaAssets.libraryTodayHero) ?? MediaAssets.libraryTodayHero,
            durationMinutes: minutes,
            tagSummary: "\(category.rawValue) · \(minutes) MIN", muscleTags: tags, sessionIndex: nil,
            overview: overview, blocks: blocks.filter { !$0.isRest }.map { "\($0.name) · \(Self.clock($0.seconds))" },
            timedBlocks: blocks
        )
    }

    static func clock(_ s: Int) -> String { s % 60 == 0 ? "\(s / 60) min" : String(format: "%d:%02d", s / 60, s % 60) }
}

/// R4-1 / D-37: what happens to today's planned session when an alternative replaces it.
enum ScheduleShift {
    enum Choice: Sendable { case replaceAndPush, replaceAndSkip, extra }

    /// Program days rotate by `completedSessions`. Push = rotation unchanged (planned session moves to the
    /// next training day); Skip = rotation advances past it (NSOD records nothing for it); Extra = unchanged.
    static func completedSessions(after choice: Choice, current: Int) -> Int {
        choice == .replaceAndSkip ? current + 1 : current
    }
}
