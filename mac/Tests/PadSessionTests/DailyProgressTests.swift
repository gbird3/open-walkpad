import Foundation
import Testing
@testable import PadSession

@Suite("Daily goal and desk break")
struct DailyProgressTests {
    @Test("today's steps add saved sessions and the open walk, and skip yesterday")
    func stepsTodayUsesSavedSessions() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_704_110_400) // 2024-01-01 12:00 UTC
        let today = WalkSession(
            id: "today",
            startedAt: now.addingTimeInterval(-600),
            endedAt: now.addingTimeInterval(-60),
            durationSec: 540,
            distanceMi: 0.4,
            steps: 1200,
            calories: 40,
            avgSpeedMph: 1.8
        )
        let yesterday = WalkSession(
            id: "yesterday",
            startedAt: now.addingTimeInterval(-90_000),
            endedAt: now.addingTimeInterval(-86_400),
            durationSec: 600,
            distanceMi: 0.5,
            steps: 900,
            calories: 30,
            avgSpeedMph: 1.6
        )
        let open = WalkSession(
            id: "open",
            startedAt: now.addingTimeInterval(-30),
            durationSec: 30,
            distanceMi: 0.02,
            steps: 80,
            calories: 2,
            avgSpeedMph: 1.5
        )
        let steps = DailyProgress.stepsToday(
            saved: [today, yesterday],
            open: open,
            now: now,
            calendar: calendar
        )
        #expect(steps == 1280)
        #expect(DailyProgress.goalFraction(steps: 4000, goal: 8000) == 0.5)
    }

    @Test("desk break countdown follows the Settings interval and turns off at zero")
    func deskBreakCountdown() {
        let start = Date(timeIntervalSince1970: 5_000)
        #expect(DailyProgress.deskBreakMinutesRemaining(intervalMinutes: 0, lastBreakAt: start, now: start) == nil)
        #expect(DailyProgress.deskBreakMinutesRemaining(intervalMinutes: 60, lastBreakAt: start, now: start) == 60)
        #expect(
            DailyProgress.deskBreakMinutesRemaining(
                intervalMinutes: 60,
                lastBreakAt: start,
                now: start.addingTimeInterval(42 * 60)
            ) == 18
        )
        #expect(
            DailyProgress.deskBreakMinutesRemaining(
                intervalMinutes: 60,
                lastBreakAt: start,
                now: start.addingTimeInterval(60 * 60)
            ) == 0
        )
    }
}
