import Foundation
import Testing
@testable import PadSession

@Suite("Apple Health Shortcuts hand-off")
struct HealthHandoffTests {
    @Test("a finished walk becomes Shortcut input with steps, distance, and duration")
    func shortcutInputIncludesWalkTotals() {
        let session = WalkSession(
            id: "walk",
            startedAt: Date(timeIntervalSince1970: 10),
            endedAt: Date(timeIntervalSince1970: 70),
            durationSec: 60,
            distanceMi: 0.12,
            steps: 240,
            calories: 8,
            avgSpeedMph: 1.8
        )
        #expect(
            HealthHandoff.shortcutInput(for: session)
                == "steps=240; miles=0.12; duration_sec=60; calories=8; steps_source=pad"
        )
        #expect(HealthHandoff.defaultShortcutName == "Open Walkpad Health")
    }
}
