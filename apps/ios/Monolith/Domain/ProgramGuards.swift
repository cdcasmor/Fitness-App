import Foundation

/// D-60 (mirrors services/api/src/program-guards.ts): limits on AI-proposed sessions, applied on device too.
/// One exercise per movement pattern (flat + incline press, squat + leg press, two hinges may pair) and an
/// exercise count that fits the session length. Keeps the AI's order.
enum ProgramGuards {
    static let maxPerPattern: [Pattern: Int] = [.horizontalPush: 2, .squat: 2, .hinge: 2]

    static func maxExercises(sessionLengthMin: Int) -> Int {
        switch sessionLengthMin {
        case ...30: 4
        case ...45: 5
        case ...60: 6
        case ...75: 7
        default: 8
        }
    }

    /// `items` are (block, exerciseId) in session order; returns the indices to keep.
    static func keep(_ items: [(block: Int, exerciseId: String)], sessionLengthMin: Int) -> [Int] {
        var perPattern: [String: Int] = [:]
        var seen = Set<String>()
        var kept: [Int] = []
        for (i, item) in items.enumerated() where !seen.contains(item.exerciseId) {
            let pattern = ExerciseCatalog.exercise(item.exerciseId)?.pattern
            let key = pattern?.rawValue ?? item.exerciseId
            let limit = pattern.flatMap { maxPerPattern[$0] } ?? 1
            guard perPattern[key, default: 0] < limit else { continue }
            perPattern[key, default: 0] += 1
            seen.insert(item.exerciseId)
            kept.append(i)
        }
        // Trim from the end (finishers, then accessories); block 1 keeps at least one lift.
        var over = kept.count - maxExercises(sessionLengthMin: sessionLengthMin)
        var j = kept.count - 1
        while over > 0, j >= 0 {
            let isLastMain = items[kept[j]].block == 1 && kept.filter { items[$0].block == 1 }.count == 1
            if !isLastMain { kept.remove(at: j); over -= 1 }
            j -= 1
        }
        return kept
    }
}
