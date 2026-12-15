import Foundation

/// R4-2b: a second plan that runs alongside the main program (Premium). Sessions are
/// deterministic picks from the alternatives catalog; nothing here touches NSOD numbers.
enum SecondPlan: String, CaseIterable, Identifiable, Sendable {
    case conditioning, running, mobility, hybrid

    var id: String { rawValue }

    /// Debug builds have Premium on (spec R4-2) until payments exist.
    static var premiumEnabled: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    var title: String {
        switch self {
        case .conditioning: "Conditioning"
        case .running: "Running"
        case .mobility: "Mobility & core"
        case .hybrid: "Hybrid (HYROX-style)"
        }
    }

    var blurb: String {
        switch self {
        case .conditioning: "Boxing rounds, HIIT and rowing to build your engine."
        case .running: "Easy aerobic runs plus one interval day."
        case .mobility: "Pilates and bodyweight control for joints and core."
        case .hybrid: "Run + station work and kettlebell conditioning."
        }
    }

    /// Rotation of alternative ids; the plan cycles through it in order.
    var rotation: [String] {
        switch self {
        case .conditioning: ["alt_boxing", "alt_row", "alt_hiit"]
        case .running: ["alt_run_easy", "alt_run_intervals", "alt_run_easy"]
        case .mobility: ["alt_pilates", "alt_calisthenics"]
        case .hybrid: ["alt_hyrox", "alt_kettlebell", "alt_run_easy"]
        }
    }

    /// The next session = rotation[n % count], where n = plan sessions completed since the plan started.
    func nextSession(completedIds: [String]) -> LibraryCatalog.ProtocolItem? {
        let n = completedIds.filter { rotation.contains($0) }.count
        let id = rotation[n % rotation.count]
        return AlternativesCatalog.items.first { $0.id == id }
    }

    /// Sessions done this week vs the weekly target, for Today and weekly volume.
    static func weekProgress(logDates: [Date], target: Int, now: Date = .now, calendar: Calendar = .current) -> (done: Int, target: Int) {
        let done = logDates.filter { calendar.isDate($0, equalTo: now, toGranularity: .weekOfYear) }.count
        return (done, target)
    }
}
