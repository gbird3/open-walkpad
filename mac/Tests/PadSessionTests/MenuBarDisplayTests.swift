import Testing
@testable import PadSession

@Suite("Menu bar readout")
struct MenuBarDisplayTests {
    private let sample = MenuBarSample(
        speedKmh: UnitConvert.kmh(fromMph: 1.8),
        durationSec: 28 * 60 + 14,
        distanceKm: UnitConvert.km(fromMiles: 0.82),
        steps: 1764,
        stepsEstimated: false,
        units: .imperial
    )

    @Test("compact units match the menu bar examples")
    func compactUnits() {
        #expect(MenuBarDisplay.format(.speed, sample: sample) == "1.8 mph")
        #expect(MenuBarDisplay.format(.time, sample: sample) == "28:14")
        #expect(MenuBarDisplay.format(.distance, sample: sample) == "0.82 mi")
        #expect(MenuBarDisplay.format(.steps, sample: sample) == "1,764")
    }

    @Test("metric menu bar speed and distance use km/h and km")
    func metricUnits() {
        var metric = sample
        metric.units = .metric
        #expect(MenuBarDisplay.format(.speed, sample: metric) == "2.9 km/h")
        #expect(MenuBarDisplay.format(.distance, sample: metric) == "1.32 km")
    }

    @Test("estimated steps keep a compact marker")
    func estimatedStepsMarker() {
        var estimated = sample
        estimated.stepsEstimated = true
        #expect(MenuBarDisplay.format(.steps, sample: estimated) == "~1,764")
    }

    @Test("rotate cycles speed, time, and distance every four seconds by default")
    func rotateDefaultOrder() {
        let rotation = MenuBarRotation.default
        #expect(rotation.intervalSeconds == 4)
        #expect(MenuBarDisplay.rotatedStat(elapsed: 0, rotation: rotation) == .speed)
        #expect(MenuBarDisplay.rotatedStat(elapsed: 3.9, rotation: rotation) == .speed)
        #expect(MenuBarDisplay.rotatedStat(elapsed: 4, rotation: rotation) == .time)
        #expect(MenuBarDisplay.rotatedStat(elapsed: 8, rotation: rotation) == .distance)
        #expect(MenuBarDisplay.rotatedStat(elapsed: 12, rotation: rotation) == .speed)
    }

    @Test("rotate includes steps only when that checkbox is on")
    func rotateIncludesCheckedStats() {
        var rotation = MenuBarRotation.default
        rotation.includeSteps = true
        rotation.intervalSeconds = 2
        #expect(MenuBarDisplay.rotationOrder(rotation) == [.speed, .time, .distance, .steps])
        #expect(MenuBarDisplay.rotatedStat(elapsed: 6, rotation: rotation) == .steps)
        rotation.includeSpeed = false
        rotation.includeTime = false
        rotation.includeDistance = false
        #expect(MenuBarDisplay.rotationOrder(rotation) == [.steps])
    }

    @Test("rotate interval stays between 2 and 10 seconds")
    func rotateIntervalClamps() {
        #expect(MenuBarDisplay.clampedInterval(1) == 2)
        #expect(MenuBarDisplay.clampedInterval(4) == 4)
        #expect(MenuBarDisplay.clampedInterval(11) == 10)
    }

    @Test("running shows the chosen stat, paused keeps the last stat, idle is icon only")
    func beltStateChoosesTitle() {
        #expect(
            MenuBarDisplay.title(
                readout: .speed,
                belt: .running,
                sample: sample,
                rotation: .default,
                elapsed: 0,
                pausedStat: nil
            ) == "1.8 mph"
        )
        #expect(
            MenuBarDisplay.title(
                readout: .rotate,
                belt: .paused,
                sample: sample,
                rotation: .default,
                elapsed: 20,
                pausedStat: .distance
            ) == "0.82 mi"
        )
        #expect(
            MenuBarDisplay.title(
                readout: .speed,
                belt: .idle,
                sample: sample,
                rotation: .default,
                elapsed: 0,
                pausedStat: nil
            ) == nil
        )
        #expect(
            MenuBarDisplay.title(
                readout: .iconOnly,
                belt: .running,
                sample: sample,
                rotation: .default,
                elapsed: 0,
                pausedStat: nil
            ) == nil
        )
    }

    @Test("each stat reserves a fixed slot wide enough for its compact text")
    func reservedSlotsCoverExamples() {
        #expect(MenuBarDisplay.reservedText(for: .speed, units: .imperial).count >= "1.8 mph".count)
        #expect(MenuBarDisplay.reservedText(for: .time, units: .imperial).count >= "28:14".count)
        #expect(MenuBarDisplay.reservedText(for: .distance, units: .imperial).count >= "0.82 mi".count)
        #expect(MenuBarDisplay.reservedText(for: .steps, units: .imperial).count >= "~1,764".count)
        let rotateSlot = MenuBarDisplay.reservedText(readout: .rotate, rotation: .default, units: .imperial)
        #expect(rotateSlot != nil)
        #expect((rotateSlot ?? "").count >= "1.8 mph".count)
        #expect(MenuBarDisplay.reservedText(readout: .iconOnly, rotation: .default, units: .imperial) == nil)
    }
}
