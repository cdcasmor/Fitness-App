import Foundation

/// The kind of weekly split (program.design 3.0.0 `splitType`). New AI programs store it; older programs,
/// imports and the starter template get it inferred from their session names and movement patterns. Pure.
enum SplitKind: String, Codable, CaseIterable, Sendable {
    case fullBody = "full_body"
    case upperLower = "upper_lower"
    case pushPullLegs = "push_pull_legs"
    case upperLowerPPL = "upper_lower_ppl"
    case bodyPart = "body_part"
    case hybrid
    case other

    var label: String {
        switch self {
        case .fullBody: "Full body"
        case .upperLower: "Upper / Lower"
        case .pushPullLegs: "Push / Pull / Legs"
        case .upperLowerPPL: "Upper / Lower + Push / Pull / Legs"
        case .bodyPart: "Body-part split"
        case .hybrid: "Hybrid split"
        case .other: "Custom split"
        }
    }

    /// What kind of day one session is.
    enum Day: Equatable { case full, upper, lower, push, pull }

    private static let lower: Set<Pattern> = [.squat, .hinge, .lunge, .calf, .hipThrust, .kneeFlexion, .kneeExtension]
    private static let push: Set<Pattern> = [.horizontalPush, .verticalPush, .elbowExtension, .lateralRaise, .chestFly]
    private static let pull: Set<Pattern> = [.horizontalPull, .verticalPull, .elbowFlexion, .rearDelt]

    /// A session's day type from its patterns (core work is ignored).
    static func day(_ patterns: [Pattern]) -> Day {
        let counted = patterns.filter { $0 != .core }
        guard !counted.isEmpty else { return .full }
        let n = Double(counted.count)
        let lowerShare = Double(counted.filter(lower.contains).count) / n
        if lowerShare >= 0.7 { return .lower }
        if lowerShare > 0.3 { return .full }
        let pushes = counted.filter(push.contains).count, pulls = counted.filter(pull.contains).count
        if pulls == 0 { return .push }
        if pushes == 0 { return .pull }
        return .upper
    }

    /// Names first (the AI and the lifter name sessions on purpose), then movement patterns.
    static func infer(labels: [String], patterns: [[Pattern]]) -> SplitKind {
        let names = labels.map { $0.uppercased() }
        let ul = names.filter { $0.contains("UPPER") || $0.contains("LOWER") }.count
        let ppl = names.filter { $0.contains("PUSH") || $0.contains("PULL") || $0.contains("LEG") }.count
        if !names.isEmpty {
            if names.allSatisfy({ $0.contains("FULL") }) { return .fullBody }
            if ul == names.count { return .upperLower }
            if ppl == names.count { return .pushPullLegs }
            if ul > 0, ppl > 0, ul + ppl == names.count { return .upperLowerPPL }
        }
        let days = patterns.map(day)
        guard !days.isEmpty else { return .other }
        let kinds = Set(days)
        if kinds == [.full] { return .fullBody }
        if kinds.isSubset(of: [.upper, .lower, .push, .pull]) && kinds.contains(.lower) {
            if kinds == [.upper, .lower] { return .upperLower }
            if kinds == [.push, .pull, .lower] { return .pushPullLegs }
            return kinds.contains(.upper) ? .upperLowerPPL : .bodyPart
        }
        return kinds.contains(.full) ? .hybrid : .other
    }

    /// "Upper / Lower · 4 days · 60 min".
    static func headline(_ kind: SplitKind, daysPerWeek: Int, sessionLengthMin: Int) -> String {
        "\(kind.label) · \(daysPerWeek) days · \(sessionLengthMin) min"
    }
}
