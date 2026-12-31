import Foundation

public enum StepSource: String, Codable, Equatable, Sendable {
    case pad
    case estimated
}

public struct ResolvedSteps: Equatable, Sendable {
    public var count: Int
    public var source: StepSource

    public init(count: Int, source: StepSource) {
        self.count = count
        self.source = source
    }
}

/// Pad steps win when the pad reports any. A zero step count with distance uses stride length.
public enum StepCount {
    /// Typical adult walking stride, 30 inches.
    public static let defaultStrideMeters = 0.762
    /// Common walking step-length ratio used when stride is derived from height.
    public static let stridePerHeight = 0.415

    public static func strideMeters(fromHeightMeters heightMeters: Double) -> Double {
        min(1.2, max(0.4, heightMeters * stridePerHeight))
    }

    public static func estimatedSteps(distanceMeters: Double, strideMeters: Double) -> Int {
        guard strideMeters > 0, distanceMeters > 0 else { return 0 }
        return Int((distanceMeters / strideMeters).rounded())
    }

    public static func resolve(
        padSteps: Int,
        walkDistanceMeters: Double,
        strideMeters: Double
    ) -> ResolvedSteps {
        if padSteps > 0 {
            return ResolvedSteps(count: padSteps, source: .pad)
        }
        let estimated = estimatedSteps(distanceMeters: walkDistanceMeters, strideMeters: strideMeters)
        if estimated > 0 {
            return ResolvedSteps(count: estimated, source: .estimated)
        }
        return ResolvedSteps(count: 0, source: .pad)
    }

    public static func walkDistanceMeters(currentKm: Double, baselineKm: Double) -> Double {
        let km = currentKm >= baselineKm ? currentKm - baselineKm : currentKm
        return max(0, (km * 1000 * 1000).rounded() / 1000)
    }
}
