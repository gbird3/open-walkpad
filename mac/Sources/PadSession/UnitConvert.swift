import Foundation

public enum DisplayUnits: String, Codable, Equatable, Sendable {
    case imperial
    case metric

    /// US and UK customary locales start in Imperial. Everyone else starts in Metric.
    public static func fromLocale(_ locale: Locale = .current) -> DisplayUnits {
        switch locale.measurementSystem {
        case .metric:
            return .metric
        default:
            return .imperial
        }
    }

    public var speedUnit: String { self == .imperial ? "mph" : "km/h" }
    public var distanceUnit: String { self == .imperial ? "mi" : "km" }
    public var strideUnit: String { self == .imperial ? "in" : "cm" }
}

/// Display conversions. Stored speeds and distances stay in km/h and km.
public enum UnitConvert {
    public static let kmPerMile = 1.609344
    public static let metersPerFoot = 0.3048
    public static let metersPerInch = 0.0254

    public static func mph(fromKmh kmh: Double) -> Double {
        kmh / kmPerMile
    }

    public static func kmh(fromMph mph: Double) -> Double {
        mph * kmPerMile
    }

    public static func miles(fromKm km: Double) -> Double {
        km / kmPerMile
    }

    public static func km(fromMiles miles: Double) -> Double {
        miles * kmPerMile
    }

    public static func roundedSpeed(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }

    public static func roundedDistance(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    public static func displaySpeed(kmh: Double, units: DisplayUnits) -> Double {
        roundedSpeed(units == .imperial ? mph(fromKmh: kmh) : kmh)
    }

    public static func kmh(fromDisplaySpeed value: Double, units: DisplayUnits) -> Double {
        units == .imperial ? kmh(fromMph: value) : value
    }

    public static func displayDistance(km: Double, units: DisplayUnits) -> Double {
        roundedDistance(units == .imperial ? miles(fromKm: km) : km)
    }

    public static func formatSpeed(kmh: Double, units: DisplayUnits, includeUnit: Bool = true) -> String {
        let value = String(format: "%.1f", displaySpeed(kmh: kmh, units: units))
        return includeUnit ? "\(value) \(units.speedUnit)" : value
    }

    public static func formatDistance(km: Double, units: DisplayUnits) -> String {
        String(format: "%.2f %@", displayDistance(km: km, units: units), units.distanceUnit)
    }

    public static func displayStride(meters: Double, units: DisplayUnits) -> Double {
        if units == .imperial {
            return (meters / metersPerInch * 10).rounded() / 10
        }
        return (meters * 1000).rounded() / 10
    }

    public static func meters(fromDisplayStride value: Double, units: DisplayUnits) -> Double {
        units == .imperial ? value * metersPerInch : value / 100
    }

    public static func heightMeters(feet: Int, inches: Int) -> Double? {
        guard (3...7).contains(feet), (0...11).contains(inches) else { return nil }
        let meters = Double(feet) * metersPerFoot + Double(inches) * metersPerInch
        guard meters > 0 else { return nil }
        return meters
    }

    public static func heightMeters(centimeters: Double) -> Double? {
        guard centimeters >= 90, centimeters <= 230 else { return nil }
        return centimeters / 100
    }

    public static func feetAndInches(fromMeters meters: Double) -> (feet: Int, inches: Int) {
        let totalInches = Int((meters / metersPerInch).rounded())
        let feet = min(7, max(3, totalInches / 12))
        let inches = min(11, max(0, totalInches - feet * 12))
        return (feet, inches)
    }

    public static func centimeters(fromMeters meters: Double) -> Int {
        min(230, max(90, Int((meters * 100).rounded())))
    }
}
