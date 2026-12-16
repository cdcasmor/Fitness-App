import Foundation

/// Skipping and reordering sessions (Cesar, 16 Dec). The program runs by session, not by calendar
/// day: a missed day simply waits ("continue where you left off"). These are the explicit moves.
enum ScheduleNav {
    /// Today's session index for a number of completed sessions.
    static func today(completed: Int, count: Int) -> Int { completed % max(1, count) }

    /// Skip today: the program moves on to the next session; nothing is logged.
    static func skipToday(completed: Int) -> Int { completed + 1 }

    /// Make `target` today's session by skipping forward to it (never backwards in the program).
    static func jump(to target: Int, completed: Int, count: Int) -> Int {
        let current = today(completed: completed, count: count)
        return completed + ((target - current) % count + count) % count
    }

    /// Sessions still to come this week after today's, in order (session indices).
    static func upNext(completed: Int, count: Int, daysPerWeek: Int, doneThisWeek: Int) -> [Int] {
        let remaining = max(0, daysPerWeek - doneThisWeek - 1)
        return (1...max(1, remaining)).prefix(remaining).map { (completed + $0) % max(1, count) }
    }
}
