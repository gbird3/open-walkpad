import Foundation

public enum DailyProgress {
    /// Steps for the local calendar day: saved sessions that ended today, plus the open walk.
    /// Live pad counters are not added again, so a saved walk is not counted twice.
    public static func stepsToday(
        saved: [WalkSession],
        open: WalkSession?,
        now: Date,
        calendar: Calendar = .current
    ) -> Int {
        let savedToday = saved.reduce(0) { total, session in
            guard let ended = session.endedAt, calendar.isDate(ended, inSameDayAs: now) else {
                return total
            }
            return total + session.steps
        }
        return savedToday + (open?.steps ?? 0)
    }

    public static func goalFraction(steps: Int, goal: Int) -> Double {
        guard goal > 0 else { return 0 }
        return min(1, Double(steps) / Double(goal))
    }

    /// Minutes until the next desk-break reminder. Nil when the reminder is off.
    public static func deskBreakMinutesRemaining(
        intervalMinutes: Int,
        lastBreakAt: Date?,
        now: Date
    ) -> Int? {
        guard intervalMinutes > 0 else { return nil }
        let start = lastBreakAt ?? now
        let elapsed = now.timeIntervalSince(start)
        let remaining = Double(intervalMinutes * 60) - elapsed
        if remaining <= 0 { return 0 }
        return Int(ceil(remaining / 60))
    }
}
