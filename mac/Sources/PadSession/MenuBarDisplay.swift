import Foundation

public enum MenuBarReadout: String, Codable, CaseIterable, Equatable, Sendable {
    case speed
    case time
    case distance
    case steps
    case rotate
    case iconOnly
}

public enum MenuBarStat: String, Codable, CaseIterable, Equatable, Sendable {
    case speed
    case time
    case distance
    case steps
}

public struct MenuBarRotation: Equatable, Sendable {
    public var includeSpeed: Bool
    public var includeTime: Bool
    public var includeDistance: Bool
    public var includeSteps: Bool
    public var intervalSeconds: Int

    public init(
        includeSpeed: Bool = true,
        includeTime: Bool = true,
        includeDistance: Bool = true,
        includeSteps: Bool = false,
        intervalSeconds: Int = 4
    ) {
        self.includeSpeed = includeSpeed
        self.includeTime = includeTime
        self.includeDistance = includeDistance
        self.includeSteps = includeSteps
        self.intervalSeconds = MenuBarDisplay.clampedInterval(intervalSeconds)
    }

    public static let `default` = MenuBarRotation()
}

public struct MenuBarSample: Equatable, Sendable {
    public var speedKmh: Double
    public var durationSec: Int
    public var distanceKm: Double
    public var steps: Int
    public var stepsEstimated: Bool
    public var units: DisplayUnits

    public init(
        speedKmh: Double,
        durationSec: Int,
        distanceKm: Double,
        steps: Int,
        stepsEstimated: Bool,
        units: DisplayUnits
    ) {
        self.speedKmh = speedKmh
        self.durationSec = durationSec
        self.distanceKm = distanceKm
        self.steps = steps
        self.stepsEstimated = stepsEstimated
        self.units = units
    }
}

public enum MenuBarDisplay {
    public static let defaultInterval = 4

    public static func clampedInterval(_ seconds: Int) -> Int {
        min(10, max(2, seconds))
    }

    public static func format(_ stat: MenuBarStat, sample: MenuBarSample) -> String {
        switch stat {
        case .speed:
            return UnitConvert.formatSpeed(kmh: sample.speedKmh, units: sample.units)
        case .time:
            return formatTime(sample.durationSec)
        case .distance:
            return UnitConvert.formatDistance(km: sample.distanceKm, units: sample.units)
        case .steps:
            return formatSteps(sample.steps, estimated: sample.stepsEstimated)
        }
    }

    public static func formatTime(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let hours = clamped / 3600
        let minutes = (clamped % 3600) / 60
        let secs = clamped % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }

    public static func formatSteps(_ count: Int, estimated: Bool) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        formatter.usesGroupingSeparator = true
        let number = formatter.string(from: NSNumber(value: count)) ?? "\(count)"
        return estimated ? "~\(number)" : number
    }

    public static func rotationOrder(_ rotation: MenuBarRotation) -> [MenuBarStat] {
        var stats: [MenuBarStat] = []
        if rotation.includeSpeed { stats.append(.speed) }
        if rotation.includeTime { stats.append(.time) }
        if rotation.includeDistance { stats.append(.distance) }
        if rotation.includeSteps { stats.append(.steps) }
        return stats.isEmpty ? [.speed] : stats
    }

    public static func rotatedStat(elapsed: TimeInterval, rotation: MenuBarRotation) -> MenuBarStat {
        let order = rotationOrder(rotation)
        let interval = Double(clampedInterval(rotation.intervalSeconds))
        let index = Int(max(0, elapsed) / interval) % order.count
        return order[index]
    }

    public static func activeStat(
        readout: MenuBarReadout,
        rotation: MenuBarRotation,
        elapsed: TimeInterval,
        pausedStat: MenuBarStat?
    ) -> MenuBarStat? {
        switch readout {
        case .iconOnly:
            return nil
        case .speed:
            return .speed
        case .time:
            return .time
        case .distance:
            return .distance
        case .steps:
            return .steps
        case .rotate:
            return pausedStat ?? rotatedStat(elapsed: elapsed, rotation: rotation)
        }
    }

    /// Nil means the status item shows the icon only.
    public static func title(
        readout: MenuBarReadout,
        belt: MenuBarIconState,
        sample: MenuBarSample?,
        rotation: MenuBarRotation,
        elapsed: TimeInterval,
        pausedStat: MenuBarStat?
    ) -> String? {
        guard let sample else { return nil }
        switch belt {
        case .idle, .connecting, .disconnected:
            return nil
        case .running:
            guard let stat = activeStat(readout: readout, rotation: rotation, elapsed: elapsed, pausedStat: nil) else {
                return nil
            }
            return format(stat, sample: sample)
        case .paused:
            let frozen = pausedStat ?? activeStat(readout: readout, rotation: rotation, elapsed: elapsed, pausedStat: nil)
            guard let frozen else { return nil }
            return format(frozen, sample: sample)
        }
    }

    public static func reservedText(for stat: MenuBarStat, units: DisplayUnits) -> String {
        switch stat {
        case .speed:
            return units == .imperial ? "10.0 mph" : "16.0 km/h"
        case .time:
            return "10:00:00"
        case .distance:
            return units == .imperial ? "10.00 mi" : "16.00 km"
        case .steps:
            return "~100,000"
        }
    }

    public static func reservedText(
        readout: MenuBarReadout,
        rotation: MenuBarRotation,
        units: DisplayUnits
    ) -> String? {
        switch readout {
        case .iconOnly:
            return nil
        case .speed:
            return reservedText(for: .speed, units: units)
        case .time:
            return reservedText(for: .time, units: units)
        case .distance:
            return reservedText(for: .distance, units: units)
        case .steps:
            return reservedText(for: .steps, units: units)
        case .rotate:
            return rotationOrder(rotation)
                .map { reservedText(for: $0, units: units) }
                .max(by: { $0.count < $1.count })
        }
    }
}
