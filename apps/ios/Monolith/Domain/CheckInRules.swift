import Foundation

enum Soreness: String, Codable, CaseIterable, Sendable { case none, mild, verySore }
enum Difficulty: String, Codable, CaseIterable, Sendable { case tooEasy, aboutRight, pushedLimits, tooMuch }
enum Pump: String, Codable, CaseIterable, Sendable { case low, good, great }

extension Soreness { var label: String { ["NONE", "MILD", "VERY SORE"][Self.allCases.firstIndex(of: self)!] } }
extension Difficulty {
    var label: String { ["TOO EASY", "ABOUT RIGHT", "PUSHED MY LIMITS", "TOO MUCH"][Self.allCases.firstIndex(of: self)!] }
}
extension Pump { var label: String { ["LOW", "GOOD", "GREAT"][Self.allCases.firstIndex(of: self)!] } }

/// Check-in set rule (F-32, D-32): sets change only here, never in NSOD.
enum CheckInRules {
    static let minSets = 2
    static let maxSets = 5

    /// Easy + low soreness → +1; too much or very sore → −1; otherwise unchanged. Skipped → unchanged.
    static func setDelta(soreness: Soreness?, difficulty: Difficulty?) -> Int {
        guard let difficulty else { return 0 }
        if difficulty == .tooMuch || soreness == .verySore { return -1 }
        if difficulty == .tooEasy && soreness != .mild { return 1 }
        return 0
    }

    static func nextSets(current: Int, soreness: Soreness?, difficulty: Difficulty?) -> Int {
        let raw = current + setDelta(soreness: soreness, difficulty: difficulty)
        return min(maxSets, max(minSets, raw))
    }

    /// C10 (D-56, owner 17 Dec): a "too easy" check-in also moves the load. If NSOD did not raise a
    /// main lift (block 1) above what was lifted, the next load is +2.5%, at least one increment.
    /// Never in a deload week and never for accessories. Returns nil when nothing changes.
    static func loadAfterTooEasy(difficulty: Difficulty?, block: Int, isDeload: Bool,
                                 lastKg: Double, targetKg: Double, incrementKg: Double) -> Double? {
        guard difficulty == .tooEasy, block == 1, !isDeload, lastKg > 0, targetKg <= lastKg + 1e-9 else { return nil }
        let bumped = Rounding.nearest(lastKg * 1.025, increment: incrementKg)
        return max(bumped, lastKg + max(incrementKg, 0.5))
    }
}

/// Mesocycle week from completed sessions (6-week blocks, week 6 = deload).
enum Mesocycle {
    static func week(completedSessions: Int, daysPerWeek: Int) -> Int {
        let perWeek = max(1, daysPerWeek)
        return (completedSessions / perWeek) % 6 + 1
    }
}
